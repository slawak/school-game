"""Add license notices and the Linux shortcut icon to Godot's desktop ZIPs."""

from copy import copy
from pathlib import Path
from shutil import copyfileobj
import sys
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


root = Path(__file__).resolve().parents[1]
notices = ("LICENSE", "dist/GODOT_LICENSE.txt", "dist/GODOT_COPYRIGHT.txt")

for path in map(Path, sys.argv[1:]):
    # Rewrite both ZIP headers consistently. Appending with zipfile can drop
    # Godot's UTF-8 flag from just the central header of its ASCII entries.
    with TemporaryDirectory(dir=path.parent) as tmp:
        output = Path(tmp) / path.name
        with ZipFile(path) as original, ZipFile(output, "w", compression=ZIP_DEFLATED) as archive:
            if not original.infolist():
                raise ValueError(f"Empty desktop export: {path}")
            for entry in original.infolist():
                # Carry over modes and other metadata, including executable bits.
                with original.open(entry) as source, archive.open(copy(entry), "w") as target:
                    copyfileobj(source, target, length=1024 * 1024)
            for notice in map(Path, notices):
                archive.write(root / notice, notice.name)
            if path.name == "after-class-linux-x86_64.zip":
                # Linux executables don't embed a file-manager or shortcut icon.
                archive.write(root / "game/art/icon.png", "after-class.png")
        output.replace(path)
