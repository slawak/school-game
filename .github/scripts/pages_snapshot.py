"""Assemble the project root and /pr/<number>/ previews for one Pages deployment."""
import json
import os
import shutil
import stat
from pathlib import Path, PurePosixPath
from zipfile import ZipFile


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
                    name.parts[0] == "pr" or stat.S_ISLNK(entry.external_attr >> 16)):
                raise ValueError(f"Unexpected Pages archive member: {entry.filename!r}")
            target = directory / name
            if entry.is_dir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                with bundle.open(entry) as src, target.open("xb") as dst:
                    shutil.copyfileobj(src, dst)


def assemble(state, candidate, output, repository, master_sha, open_pulls, event_pr, source_sha):
    live = {pr["number"]: pr["head"]["sha"] for page in open_pulls for pr in page
            if pr["base"]["ref"] == "master" and (pr["head"]["repo"] or {}).get("full_name") == repository}
    previews = state / "previews"
    previews.mkdir(exist_ok=True)
    for old in previews.glob("*.zip"):
        if int(old.stem) not in live:
            old.unlink()

    root = state / "master.zip"
    listed_preview = None
    if event_pr is None and master_sha == source_sha:
        shutil.copyfile(candidate / "candidate.zip", root)
    elif event_pr is not None and live.get(event_pr["number"]) == event_pr["head"]["sha"] and (candidate / "candidate.zip").is_file():
        listed_preview = event_pr["number"]
        shutil.copyfile(candidate / "candidate.zip", previews / f"{listed_preview}.zip")

    if not root.exists():
        if not any(previews.glob("*.zip")):
            return False, None  # A close or superseded first run has no published previews.
        if not (candidate / "seed.sha").is_file() or (candidate / "seed.sha").read_text().strip() != master_sha:
            raise ValueError("master moved during the first preview build. Rerun the workflow to seed the current stable game.")
        shutil.copyfile(candidate / "seed.zip", root)

    unpack_site(root, output)
    for archive in sorted(previews.glob("*.zip")):
        unpack_site(archive, output / "pr" / archive.stem)
    return True, listed_preview


def main():
    tmp = Path(os.environ["RUNNER_TEMP"])
    event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())
    event_pr = event["pull_request"] if os.environ["GITHUB_EVENT_NAME"] == "pull_request" else None
    ready, preview = assemble(
        tmp / "pages-state", tmp / "candidate", tmp / "combined-site", os.environ["GITHUB_REPOSITORY"],
        (tmp / "master.sha").read_text().strip(), json.loads((tmp / "open-pulls.json").read_text()),
        event_pr, os.environ["GITHUB_SHA"],
    )
    with Path(os.environ["GITHUB_OUTPUT"]).open("a") as out:
        print(f"ready={str(ready).lower()}", file=out)
        print(f"preview={preview or ''}", file=out)


if __name__ == "__main__":
    main()
