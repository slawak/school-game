"""Public GitHub build discovery and installation for the Linux playtest launcher."""

import argparse
import configparser
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from dataclasses import dataclass
import fcntl
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import shutil
import stat
import sys
import tempfile
from urllib.error import HTTPError
from urllib.parse import urljoin, urlsplit
from urllib.request import build_opener, HTTPRedirectHandler, Request
from zipfile import BadZipFile, ZipFile


OFFICIAL = "slawak/school-game"
EXE = "after-class-linux-x86_64"
PACK = EXE + ".pck"
ASSET = EXE + ".zip"
MEMBERS = {EXE, PACK, "after-class.png", "LICENSE", "GODOT_LICENSE.txt", "GODOT_COPYRIGHT.txt"}
DIGEST = re.compile(r"[0-9a-f]{64}")
ENTRY_ID = re.compile(r"release|pr-[1-9][0-9]*")
MAX_ZIP = 1024 ** 3
MAX_EXPANDED = 2 * MAX_ZIP
RELEASE_CDN = {"github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com",
               "github-releases.githubusercontent.com"}
SERVICE_ERRORS = (ValueError, KeyError, TypeError, OSError, http.client.HTTPException, BadZipFile, configparser.Error)


def xdg(variable, fallback):
    path = Path(os.environ.get(variable, ""))
    return path if path.is_absolute() else Path.home() / fallback


def config_path():
    return xdg("XDG_CONFIG_HOME", ".config") / "after-class-launcher" / "config.ini"


def atomic_text(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as out:
        tmp = Path(out.name)
        try:
            out.write(text)
            out.flush()
            tmp.replace(path)
        finally:
            tmp.unlink(missing_ok=True)


def read_json(path, default):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return default


def https_host(url):
    parsed = urlsplit(url)
    if (parsed.scheme != "https" or not parsed.hostname or parsed.username is not None
            or parsed.password is not None or parsed.fragment or parsed.port not in (443, None)):
        raise ValueError("A public HTTPS URL without embedded credentials is required.")
    return parsed.hostname.lower()


@dataclass(frozen=True)
class Source:
    repository: str = OFFICIAL
    preview_index_url: str = ""

    def __post_init__(self):
        if not re.fullmatch(r"[a-zA-Z0-9-]+/[a-zA-Z0-9_.-]+", self.repository) or self.repository.split("/")[1] in (".", ".."):
            raise ValueError("Enter a GitHub repository as owner/repository.")
        if self.preview_index_url:
            https_host(self.preview_index_url)

    @property
    def root(self):
        return xdg("XDG_DATA_HOME", ".local/share") / "after-class-launcher" / "repos" / self.repository.lower()

    @property
    def index(self):
        owner, repo = self.repository.split("/")
        host = owner.lower() + ".github.io"
        prefix = "" if repo.lower() == host else "/" + repo
        return self.preview_index_url or f"https://{host}{prefix}/playtests.json"

    def as_dict(self):
        return {"repository": self.repository, "preview_index_url": self.preview_index_url}


def get_source():
    config = configparser.ConfigParser(interpolation=None)
    config.read([Path(__file__).with_name("default-source.ini"), config_path()], encoding="utf-8")
    return Source(config.get("source", "repository", fallback=OFFICIAL),
                  config.get("source", "preview_index_url", fallback=""))


def set_source(repo, index_url=""):
    source = Source(repo.strip(), index_url.strip())
    if any(c.isspace() for c in source.preview_index_url):
        raise ValueError("The preview index URL cannot contain whitespace.")
    atomic_text(config_path(), f"[source]\nrepository = {source.repository}\npreview_index_url = {source.preview_index_url}\n")
    return source.as_dict()


class Redirects(HTTPRedirectHandler):
    def __init__(self, hosts):
        self.hosts = hosts

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if https_host(newurl) not in self.hosts:
            raise ValueError("Unexpected download redirect. Check the update source or custom Pages URL.")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def request(url, hosts, timeout):
    if https_host(url) not in hosts:
        raise ValueError("Download URL does not belong to the configured source.")
    req = Request(url, headers={"User-Agent": "After-Class-Playtests/1"})
    return build_opener(Redirects(hosts)).open(req, timeout=timeout)


def fetch_json(url):
    with request(url, {https_host(url)}, timeout=7) as remote:
        raw = remote.read(4 * 1024 * 1024 + 1)
    if len(raw) > 4 * 1024 * 1024:
        raise ValueError("Build index is too large.")
    data = json.loads(raw)
    if not isinstance(data, dict):
        raise ValueError("Invalid build index.")
    return data


def package(entry_id, title, version, url, digest, size):
    if not isinstance(digest, str) or not DIGEST.fullmatch(digest):
        raise ValueError("Build metadata is missing its SHA-256 checksum.")
    if type(size) is not int or not 0 < size <= MAX_ZIP:
        raise ValueError("Invalid package size.")
    if not isinstance(version, str) or not version.strip() or not isinstance(title, str):
        raise ValueError("Invalid build version or title.")
    return dict(id=entry_id, title=title, version=version, url=url, sha256=digest, size=size)


def release_entries(source):
    try:
        release = fetch_json(f"https://api.github.com/repos/{source.repository}/releases/latest")
    except HTTPError as exc:
        if exc.code == 404:
            return []
        raise
    if release.get("draft") or release.get("prerelease"):
        return []
    asset = next((item for item in release["assets"] if item.get("name") == ASSET), None)
    if not asset:
        raise ValueError(f"The latest release has no {ASSET}.")
    url = asset["browser_download_url"]
    prefix = f"/{source.repository}/releases/download/".lower()
    if https_host(url) != "github.com" or not urlsplit(url).path.lower().startswith(prefix):
        raise ValueError("Release asset is outside the configured repository.")
    digest = str(asset.get("digest", "")).removeprefix("sha256:")
    return [package("release", "Latest release", release["tag_name"], url, digest, asset["size"])]


def preview_entries(source):
    index = fetch_json(source.index)
    if index.get("schema") != 1 or str(index.get("repository", "")).lower() != source.repository.lower():
        raise ValueError("PR index schema or repository does not match the configured source.")
    entries = {}
    for item in index["pull_requests"]:
        number, sha = item["number"], item["sha"]
        if type(number) is not int or number < 1 or number in entries or not re.fullmatch(r"[0-9a-f]{40}", sha):
            raise ValueError("Invalid or duplicate PR build in index.")
        url = urljoin(source.index, item["url"])
        if https_host(url) != https_host(source.index):
            raise ValueError("PR package is outside the configured preview host.")
        entries[number] = package(f"pr-{number}", f"PR #{number} · {item['title']}", sha[:8],
                                  url, item["sha256"], item["size"])
    return [entries[n] for n in sorted(entries, reverse=True)]


def slot(source, entry_id):
    if not ENTRY_ID.fullmatch(entry_id):
        raise ValueError("Invalid build selection.")
    return source.root / "installed" / entry_id


def active_build(directory):
    build = read_json(directory / "active.json", None)
    if not build or not DIGEST.fullmatch(build["sha256"]):
        return None
    target = directory / build["sha256"]
    return build if (target / EXE).is_file() and (target / PACK).is_file() else None


def channel_cache(source, name):
    # A custom index is a different feed even when configured for the same repo.
    suffix = hashlib.sha256(source.index.encode()).hexdigest()[:16] if name == "PRs" else "release"
    return source.root / f"catalog-{suffix}.json"


def load_channel(source, name, fetch, offline):
    cache = channel_cache(source, name)
    warning = ""
    if not offline:
        try:
            entries = fetch(source)
            atomic_text(cache, json.dumps(entries))
            return entries, True, ""
        except SERVICE_ERRORS as exc:
            warning = f"{name}: {exc}"
    return read_json(cache, []), False, warning


def catalog(offline=False):
    source = get_source()
    feeds = (("Release", release_entries), ("PRs", preview_entries))
    with ThreadPoolExecutor(max_workers=2) as pool:
        jobs = [pool.submit(load_channel, source, name, fetch, offline) for name, fetch in feeds]
        channels = [job.result() for job in jobs]
    entries = {}
    warnings = []
    for items, online, warning in channels:
        if warning:
            warnings.append(warning)
        for item in items:
            installed = active_build(slot(source, item["id"]))
            action = "download" if online else "unavailable"
            if installed:
                action = "update" if online and item["sha256"] != installed["sha256"] else "play"
            entries[item["id"]] = dict(item, action=action, installed_version=installed["version"] if installed else "")
    for path in sorted((source.root / "installed").glob("*")):
        if ENTRY_ID.fullmatch(path.name) and path.name not in entries:
            installed = active_build(path)
            if installed:
                entries[path.name] = dict(installed, title=installed["title"] + " (installed only)", action="play",
                                          installed_version=installed["version"])
    return dict(source.as_dict(), entries=sorted(entries.values(), key=lambda item: item["id"] != "release"),
                warning=" · ".join(warnings))


@contextmanager
def locked(directory, operation):
    directory.mkdir(parents=True, exist_ok=True)
    with (directory / "build.lock").open("a+b") as lock:
        try:
            fcntl.flock(lock, operation | fcntl.LOCK_NB)
        except BlockingIOError as exc:
            raise ValueError("This build is in use. Close the game or wait for the other update.") from exc
        yield lock


def download(entry, hosts, target):
    digest = hashlib.sha256()
    size = 0
    with request(entry["url"], hosts, timeout=30) as response, target.open("xb") as out:
        while chunk := response.read(1024 * 1024):
            size += len(chunk)
            if size > entry["size"]:
                raise ValueError("Download exceeds the published size.")
            digest.update(chunk)
            out.write(chunk)
    if size != entry["size"] or digest.hexdigest() != entry["sha256"]:
        raise ValueError("Download size or SHA-256 does not match. Your installed build is unchanged.")


def unpack(archive, target):
    target.mkdir()
    with ZipFile(archive) as zipped:
        infos = zipped.infolist()
        names = {i.filename for i in infos}
        if (not {EXE, PACK} <= names or not names <= MEMBERS or len(names) != len(infos)
                or sum(i.file_size for i in infos) > MAX_EXPANDED):
            raise ValueError("Unexpected contents in the Linux package.")
        for member in infos:
            if stat.S_IFMT(member.external_attr >> 16) not in (0, stat.S_IFREG) or member.flag_bits & 1:
                raise ValueError("Invalid Linux package member.")
            with zipped.open(member) as src, (target / member.filename).open("xb") as dst:
                shutil.copyfileobj(src, dst, length=1024 * 1024)
    (target / EXE).chmod(0o755)


def selected_source(expected_repository):
    source = get_source()
    if expected_repository is not None and source.repository.lower() != expected_repository.lower():
        raise ValueError("The update source changed. Refresh the launcher and choose the build again.")
    return source


def install(entry_id, expected_repository=None):
    source = selected_source(expected_repository)
    directory = slot(source, entry_id)
    cache = channel_cache(source, "Release" if entry_id == "release" else "PRs")
    with locked(directory, fcntl.LOCK_EX):
        # The picker or the system can terminate a download before its finally block.
        # This slot has no other writer now; never touch another build's staging area.
        for leftover in directory.glob(".staging-*"):
            if leftover.is_dir() and not leftover.is_symlink():
                shutil.rmtree(leftover)
        items = read_json(cache, [])
        entry = next((i for i in items if i["id"] == entry_id), None)
        if not entry:
            raise ValueError("This build is no longer listed. Refresh the launcher.")
        if not DIGEST.fullmatch(entry["sha256"]):
            raise ValueError("Invalid build checksum.")
        active = active_build(directory)
        if not active or active["sha256"] != entry["sha256"]:
            hosts = RELEASE_CDN if entry_id == "release" else {https_host(source.index)}
            with tempfile.TemporaryDirectory(prefix=".staging-", dir=directory) as tmp:
                stage = Path(tmp)
                archive = stage / "package.zip"
                download(entry, hosts, archive)
                unpack(archive, stage / "build")
                dest = directory / entry["sha256"]
                # A crash can leave a completed, unselected directory behind.
                if dest.exists():
                    shutil.rmtree(dest)
                (stage / "build").rename(dest)
        atomic_text(directory / "active.json", json.dumps(entry))
        # One previous revision survives a successful upgrade; incomplete attempts never replace the active one.
        if active and active["sha256"] != entry["sha256"]:
            for old in directory.iterdir():
                if DIGEST.fullmatch(old.name) and old.name not in {entry["sha256"], active["sha256"]}:
                    shutil.rmtree(old, ignore_errors=True)
    return {"id": entry_id, "installed_version": entry["version"]}


def launch_game(entry_id, expected_repository=None):
    source = selected_source(expected_repository)
    directory = slot(source, entry_id)
    with locked(directory, fcntl.LOCK_SH) as lock:
        active = active_build(directory)
        if not active:
            raise ValueError("Download this build first.")
        build = directory / active["sha256"]
        env = os.environ.copy()
        if entry_id != "release" or source.repository.lower() != OFFICIAL:
            save_root = source.root / "saves" / entry_id
            save_root.mkdir(parents=True, exist_ok=True)
            env["XDG_DATA_HOME"] = str(save_root)
        os.chdir(build)
        # Keep the installed version protected while the native game is running.
        os.set_inheritable(lock.fileno(), True)
        os.execve(build / EXE, [str(build / EXE), "--", "--fullscreen", "--sound"], env)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("catalog").add_argument("--offline", action="store_true")
    setup = sub.add_parser("set-source")
    setup.add_argument("repository")
    setup.add_argument("index_url", nargs="?", default="")
    update = sub.add_parser("install")
    update.add_argument("entry_id")
    update.add_argument("--repository")
    args = parser.parse_args()
    try:
        if args.command == "catalog":
            result = catalog(args.offline)
        elif args.command == "set-source":
            result = set_source(args.repository, args.index_url)
        else:
            result = install(args.entry_id, args.repository)
    except SERVICE_ERRORS as exc:
        print(json.dumps({"error": str(exc)}))
        return 1
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    sys.exit(main())
