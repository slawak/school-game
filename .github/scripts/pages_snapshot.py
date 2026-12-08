"""Assemble the project root and /pr/<number>/ previews for one Pages deployment."""
import hashlib
import json
import os
import shutil
import stat
from collections import defaultdict
from pathlib import Path, PurePosixPath
from zipfile import ZipFile


GAME_ZIP = "after-class-linux-x86_64.zip"
LAUNCHER_ZIP = "after-class-launcher-linux-x86_64.zip"


def unpack_site(archive, directory):
    """Treat the candidate as static files, never as checkout contents or a command."""
    with ZipFile(archive) as bundle:
        names = set(bundle.namelist())
        required = {"index.html", "godot/index.html", "godot/index.pck", "godot/index.wasm", "after-class-source.zip"}
        if not required <= names:
            raise ValueError(f"{archive.name} is missing site files: {sorted(required - names)}")
        for entry in bundle.infolist():
            name = PurePosixPath(entry.filename)
            if (not name.parts or name.is_absolute() or "\\" in entry.filename or
                    ".." in name.parts or any(part.startswith(".") for part in name.parts) or
                    name.parts[0] in {"pr", "native", "playtests.json", GAME_ZIP, LAUNCHER_ZIP} or stat.S_ISLNK(entry.external_attr >> 16)):
                raise ValueError(f"Unexpected Pages archive member: {entry.filename!r}")
            target = directory / name
            if entry.is_dir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                with bundle.open(entry) as src, target.open("xb") as dst:
                    shutil.copyfileobj(src, dst)


def eligible_pulls(pages, repository, default_branch):
    """Include same-repository PRs whose open branch stack reaches the default branch."""
    children = defaultdict(list)
    for page in pages:
        for pr in page:
            if (pr["head"]["repo"] or {}).get("full_name") == repository:
                children[pr["base"]["ref"]].append(pr)
    live = {}
    pending = [default_branch]
    while pending:
        base = pending.pop()
        for pr in children.pop(base, []):
            live[pr["number"]] = pr
            pending.append(pr["head"]["ref"])
    return live


def save_native(candidate, directory, sha):
    directory.mkdir(parents=True, exist_ok=True)
    for name in (GAME_ZIP, LAUNCHER_ZIP):
        path = candidate / name
        if not 0 < path.stat().st_size <= 100 * 1024 * 1024:
            raise ValueError(f"{name} must fit in one GitHub snapshot blob (100 MiB).")
        shutil.copyfile(path, directory / name)
    game = directory / GAME_ZIP
    with game.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    (directory / "build.json").write_text(json.dumps({"sha": sha, "sha256": digest, "size": game.stat().st_size}))


def assemble(state, candidate, output, repository, master_sha, open_pulls, event_pr, source_sha, default_branch="master"):
    live = eligible_pulls(open_pulls, repository, default_branch)
    previews = state / "previews"
    previews.mkdir(exist_ok=True)
    native = state / "native"
    native.mkdir(exist_ok=True)
    for old in previews.glob("*.zip"):
        if int(old.stem) not in live:
            old.unlink()
    for old in native.iterdir():
        if int(old.name) not in live:
            shutil.rmtree(old)

    root = state / "master.zip"
    listed_preview = None
    if event_pr is None and master_sha == source_sha:
        shutil.copyfile(candidate / "candidate.zip", root)
    elif event_pr is not None and (candidate / "candidate.zip").is_file():
        pr = live.get(event_pr["number"])
        if pr and pr["head"]["sha"] == event_pr["head"]["sha"] and pr["base"]["ref"] == event_pr["base"]["ref"]:
            listed_preview = pr["number"]
            save_native(candidate, native / str(listed_preview), pr["head"]["sha"])
            shutil.copyfile(candidate / "candidate.zip", previews / f"{listed_preview}.zip")

    if not root.exists():
        if not any(previews.glob("*.zip")):
            return False, None  # A close or superseded first run has no published previews.
        if not (candidate / "seed.sha").is_file() or (candidate / "seed.sha").read_text().strip() != master_sha:
            raise ValueError("master moved during the first preview build. Rerun the workflow to seed the current stable game.")
        shutil.copyfile(candidate / "seed.zip", root)

    unpack_site(root, output)
    entries = []
    for archive in sorted(previews.glob("*.zip"), key=lambda path: int(path.stem)):
        number = int(archive.stem)
        pr_directory = output / "pr" / archive.stem
        unpack_site(archive, pr_directory)
        saved = native / archive.stem
        if not saved.exists():
            continue  # Web-only snapshots written before Linux previews were introduced.
        build = json.loads((saved / "build.json").read_text())
        asset = Path("pr") / archive.stem / "native" / build["sha"] / GAME_ZIP
        (output / asset).parent.mkdir(parents=True)
        shutil.copyfile(saved / GAME_ZIP, output / asset)
        shutil.copyfile(saved / LAUNCHER_ZIP, pr_directory / LAUNCHER_ZIP)
        entries.append(dict(number=number, title=live[number]["title"], url=asset.as_posix(), **build))
    index = {"schema": 1, "repository": repository, "pull_requests": entries}
    (output / "playtests.json").write_text(json.dumps(index, indent=2) + "\n", encoding="utf-8")
    return True, listed_preview


def main():
    tmp = Path(os.environ["RUNNER_TEMP"])
    event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())
    event_pr = event["pull_request"] if os.environ["GITHUB_EVENT_NAME"] == "pull_request" else None
    ready, preview = assemble(
        tmp / "pages-state", tmp / "candidate", tmp / "combined-site", os.environ["GITHUB_REPOSITORY"],
        (tmp / "master.sha").read_text().strip(), json.loads((tmp / "open-pulls.json").read_text()),
        event_pr, os.environ["GITHUB_SHA"], event["repository"]["default_branch"],
    )
    with Path(os.environ["GITHUB_OUTPUT"]).open("a") as out:
        print(f"ready={str(ready).lower()}", file=out)
        print(f"preview={preview or ''}", file=out)


if __name__ == "__main__":
    main()
