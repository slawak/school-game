#!/usr/bin/env python3
"""Install the After Class Deck launcher from its extracted Linux package."""

import argparse
import filecmp
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import steam_shortcut as steam


TITLE = "After Class Playtests"
RUNTIME_FILES = (
    "launch.py", "service.py", "default-source.ini", "after-class-picker",
    "after-class-picker.pck", "after-class.png", "LICENSE",
    "GODOT_LICENSE.txt", "GODOT_COPYRIGHT.txt",
)
EXECUTABLES = {"launch.py", "after-class-picker"}


def install_root():
    root = os.environ.get("XDG_DATA_HOME")
    base = Path(root) if root and Path(root).is_absolute() else Path.home() / ".local/share"
    return base / "after-class-launcher"


def install_runtime(source, root):
    """Keep the Steam path stable and switch to a complete launcher in one rename."""
    import fcntl  # This installer targets SteamOS / Linux only.

    root.mkdir(parents=True, exist_ok=True)
    builds = root / "launcher-builds"
    builds.mkdir(exist_ok=True)
    app = root / "app"
    with (root / ".installer.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        for name in RUNTIME_FILES:
            path = source / name
            if not path.is_file() or path.is_symlink():
                raise ValueError(f"Missing package file: {name}. Extract the entire launcher ZIP first.")
        if app.exists() and not app.is_symlink():
            raise ValueError(f"{app} already exists as a regular file or directory; nothing was replaced.")
        previous = app.resolve() if app.is_symlink() else None
        if previous is not None and previous.parent == builds and all(
            (previous / name).is_file()
            and filecmp.cmp(source / name, previous / name, shallow=False)
            and (name not in EXECUTABLES or os.access(previous / name, os.X_OK))
            for name in RUNTIME_FILES
        ):
            return app / "launch.py"

        target = Path(tempfile.mkdtemp(prefix="build-", dir=builds))
        try:
            for name in RUNTIME_FILES:
                dest = target / name
                shutil.copyfile(source / name, dest)
                dest.chmod(0o755 if name in EXECUTABLES else 0o644)
            with tempfile.TemporaryDirectory(dir=root) as tmp:
                link = Path(tmp) / "app"
                link.symlink_to(target.relative_to(root))
                os.replace(link, app)
        except BaseException:
            shutil.rmtree(target)
            raise
        # A launcher already open can keep using its old binary and game pack.
        for old in builds.glob("build-*"):
            if old not in (target, previous) and old.is_dir() and not old.is_symlink():
                shutil.rmtree(old, ignore_errors=True)
    return app / "launch.py"


class Dialogs:
    """Use a native desktop dialog when started from Dolphin."""

    def __init__(self):
        self.tool = next((name for name in ("kdialog", "zenity") if shutil.which(name)), None)

    def message(self, message, error=False):
        if self.tool == "kdialog":
            subprocess.run(["kdialog", "--title", TITLE, "--error" if error else "--msgbox", message])
        elif self.tool == "zenity":
            subprocess.run(["zenity", "--title", TITLE, "--error" if error else "--info",
                            "--no-markup", "--text", message])
        elif shutil.which("notify-send"):
            subprocess.run(["notify-send", TITLE, message])

    def retry_after_steam(self):
        message = ("The launcher files are installed. Select Steam → Exit in Desktop Mode, "
                   "then choose Retry to add the new Steam library entry.")
        if self.tool == "kdialog":
            return subprocess.run(["kdialog", "--title", TITLE, "--yes-label", "Retry",
                                   "--no-label", "Cancel", "--yesno", message]).returncode == 0
        if self.tool == "zenity":
            return subprocess.run(["zenity", "--title", TITLE, "--question", "--ok-label", "Retry",
                                   "--cancel-label", "Cancel", "--text", message]).returncode == 0
        return False

    def choose_account(self, profiles):
        prompt = "Choose the Steam account to receive the After Class Playtests entry."
        if self.tool == "kdialog":
            args = ["kdialog", "--title", TITLE, "--menu", prompt]
            for account in profiles:
                args.extend([account, account])
        elif self.tool == "zenity":
            args = ["zenity", "--title", TITLE, "--list", "--text", prompt,
                    "--column", "Steam account", *profiles]
        else:
            return None
        result = subprocess.run(args, capture_output=True, text=True)
        return result.stdout.strip() if result.returncode == 0 else None


def install(source, root, steam_root=None, account=None, files_only=False, dialogs=None):
    if sys.platform != "linux":
        raise ValueError("This launcher package is for Steam Deck and Linux x86-64.")
    exe = install_runtime(source, root)
    manual = f"In Steam, use Games → Add a Non-Steam Game → Browse and select {exe}."
    if files_only:
        return f"Launcher files installed. {manual}"
    try:
        while True:
            try:
                steam.check_steam_closed()
                break
            except steam.SteamRunning:
                if dialogs is None or not dialogs.retry_after_steam():
                    raise
        if not account and dialogs is not None:
            profiles = steam.steam_profiles(steam_root)
            if len(profiles) > 1:
                account = dialogs.choose_account(profiles)
                if account is None:
                    return f"Launcher files installed. No Steam account selected. {manual}"
        path = steam.shortcuts_path(steam_root, account)
        # Keep the symlink in the literal shortcut target; resolving it changes Steam's app ID.
        steam.write_shortcut(path, exe, True, name=TITLE.encode(), launch_options=b"")
    except (OSError, ValueError) as error:
        raise ValueError(f"{error}\n\nLauncher files are installed. {manual}") from error
    return f"Open Steam and choose {TITLE} in your Library. Your original After Class entry is still available."


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--files-only", action="store_true", help="Copy files without editing the Steam library")
    parser.add_argument("--steam-root", default=os.environ.get("STEAM_ROOT") or None)
    parser.add_argument("--steam-user-id", default=os.environ.get("STEAM_USER_ID") or None)
    parser.add_argument("--gui", action="store_true", help="Show desktop dialogs")
    args = parser.parse_args()
    dialogs = Dialogs() if args.gui else None
    try:
        message = install(Path(__file__).resolve().parent, install_root(), args.steam_root,
                          args.steam_user_id, args.files_only, dialogs)
    except (OSError, ValueError, RecursionError, subprocess.SubprocessError) as error:
        print(str(error), file=sys.stderr)
        if dialogs:
            dialogs.message(str(error), error=True)
        return 1
    print(message)
    if dialogs:
        dialogs.message(message)
    return 0


if __name__ == "__main__":
    sys.exit(main())
