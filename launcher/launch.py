#!/usr/bin/env python3
"""Steam entry point. Close the picker before handing its process to the game."""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import service


APP = Path(__file__).resolve().parent


def choose(error=""):
    # Each invocation gets a private result file. Closing the picker selects nothing.
    with tempfile.TemporaryDirectory(prefix="after-class-picker-") as temp:
        selection = Path(temp) / "selection"
        env = dict(os.environ, AFTER_CLASS_LAUNCHER_SERVICE=str(APP / "service.py"),
                   AFTER_CLASS_LAUNCHER_SELECTION=str(selection), AFTER_CLASS_LAUNCHER_ERROR=error)
        picker = subprocess.run([str(APP / "after-class-picker")], cwd=APP, env=env)
        if picker.returncode or not selection.is_file():
            return picker.returncode, None
        return 0, selection.read_text(encoding="utf-8")


def main():
    error = ""
    while True:
        status, choice = choose(error)
        if status or choice is None:
            return status
        try:
            selection = json.loads(choice)
            if not isinstance(selection, dict) or not all(
                isinstance(selection.get(key), str) and selection[key] for key in ("repository", "id")
            ):
                raise ValueError("Invalid selection. Please pick a build again.")
            # The picker has exited. The game now inherits the Steam launch environment.
            service.launch_game(selection["id"], expected_repository=selection["repository"])
        except (OSError, ValueError, RuntimeError) as problem:
            error = f"Could not start the installed game: {problem}"


if __name__ == "__main__":
    sys.exit(main())
