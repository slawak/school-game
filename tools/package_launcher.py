"""Package the exported Deck picker and its Python runtime/one-time installer."""

import os
import re
import stat
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[1]
PACKAGE = "after-class-launcher-linux-x86_64.zip"
INSTALLER = "Install After Class Playtests.desktop"


def main():
    repository = os.environ.get("LAUNCHER_REPOSITORY") or os.environ.get("GITHUB_REPOSITORY") or "slawak/school-game"
    if not re.fullmatch(r"[a-zA-Z0-9-]+/[a-zA-Z0-9_.-]+", repository) or repository.split("/")[1] in (".", ".."):
        raise ValueError("LAUNCHER_REPOSITORY must be a GitHub owner/repository")

    release = ROOT / "build/release"
    release.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=release) as tmp:
        target = Path(tmp) / PACKAGE
        with ZipFile(target, "w", compression=ZIP_DEFLATED, compresslevel=6) as archive:
            for name in ("after-class-picker", "after-class-picker.pck"):
                archive.write(ROOT / "build/launcher" / name, name)
            for name in ("launch.py", "install.py", "service.py", INSTALLER, "Install Playtests.sh"):
                archive.write(ROOT / "launcher" / name, name)
            for name in ("LICENSE", "dist/GODOT_LICENSE.txt", "dist/GODOT_COPYRIGHT.txt", "tools/steam_shortcut.py"):
                archive.write(ROOT / name, Path(name).name)
            archive.write(ROOT / "game/art/icon.png", "after-class.png")
            defaults = ZipInfo("default-source.ini")
            defaults.external_attr = (stat.S_IFREG | 0o644) << 16
            archive.writestr(defaults, f"[source]\nrepository = {repository}\n")
        target.replace(release / PACKAGE)
    print(f"Packaged {release / PACKAGE} (default source {repository})")


if __name__ == "__main__":
    main()
