"""Run the native Godot picker against a temporary service and exercise controller input."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def fixture(args):
    with open(os.environ["PICKER_REQUESTS"], "a") as calls:
        calls.write(json.dumps(args) + "\n")
    repo_file = Path(os.environ["PICKER_SOURCE"])
    if os.environ["PICKER_SCENARIO"] == "recover" and args[0] == "catalog" and not repo_file.exists():
        print(json.dumps({"error": "Invalid source settings"}))
        sys.exit(1)
    repo = repo_file.read_text() if repo_file.exists() else "test/school"
    if args[0] == "set-source":
        repo_file.write_text(args[1])
        return {}
    if args[0] == "install":
        return {"id": args[1], "installed_version": "abcdef12"}
    if os.environ["PICKER_SCENARIO"] == "offline" and "--offline" not in args:
        time.sleep(20)
    offline = "--offline" in args
    return {"repository": repo, "preview_index_url": "", "warning": "",
            "entries": [
                {"id": "release", "title": "Latest release", "version": "v0.7.0",
                 "installed_version": "v0.7.0", "action": "play"},
                {"id": "pr-2", "title": "PR #2 · Deck launcher", "version": "abcdef12",
                 "installed_version": "12345678", "action": "play" if offline else "update"},
            ]}


def test(scenario):
    with tempfile.TemporaryDirectory() as folder:
        data = Path(folder)
        selection = data / "selection"
        calls = data / "calls"
        env = dict(os.environ, XDG_DATA_HOME=folder, PICKER_SCENARIO=scenario,
                   AFTER_CLASS_LAUNCHER_SERVICE=str(Path(__file__).resolve()),
                   AFTER_CLASS_LAUNCHER_SELECTION=str(selection), PICKER_REQUESTS=str(calls),
                   PICKER_SOURCE=str(data / "source"))
        result = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path",
                                 str(ROOT / "launcher/ui"), "--script", str(ROOT / "tests/launcher_picker_test.gd")],
                                env=env, text=True, capture_output=True, timeout=16)
        assert result.returncode == 0 and selection.exists(), result.stdout + result.stderr
        source = "example/fork" if scenario in ("settings", "recover") else "test/school"
        assert json.loads(selection.read_text()) == {"repository": source, "id": "pr-2"}
        requests = [json.loads(line) for line in calls.read_text().splitlines()]
        expected_installs = [["install", "pr-2", "--repository", source]] if scenario in ("update", "settings", "recover") else []
        assert [args for args in requests if args[0] == "install"] == expected_installs, requests
        if scenario == "offline":
            assert ["catalog", "--offline"] in requests, requests
        if scenario in ("settings", "recover"):
            assert ["set-source", "example/fork", ""] in requests, requests
        print("PASS launcher UI", scenario)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        print(json.dumps(fixture(sys.argv[1:])))
    else:
        for name in ("update", "installed", "offline", "settings", "recover"):
            test(name)
