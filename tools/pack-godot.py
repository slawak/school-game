#!/usr/bin/env python3
"""Build a Godot main pack from source-only scenes, scripts and raw assets.

The hosted launcher loads this ZIP with Godot's --main-pack argument. The
project avoids import-generated resources, so a native editor is optional
for this build. For projects using imported assets, use the Web export preset.
"""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import os
import re

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "game"
DEST = ROOT / "dist" / "godot" / "school.zip"
EXTENSIONS = {".godot", ".tscn", ".gd", ".tres", ".png", ".json", ".ttf", ".wav", ".ogg"}

def main():
    files = [p for p in sorted(PROJECT.rglob("*")) if p.is_file()
             and not any(part.startswith(".") for part in p.relative_to(PROJECT).parts)
             and p.suffix.lower() in EXTENSIONS]
    for name in ("project.godot", "main.tscn", "main.gd"):
        if PROJECT / name not in files:
            raise SystemExit(f"Missing required project file: {name}")
    members = {path.relative_to(PROJECT).as_posix() for path in files}
    for path in files:
        if path.suffix not in {".gd", ".tscn", ".godot"}:
            continue
        for match in re.finditer(r"""["']res://([^"']+\.(?:gd|tscn|tres|png))["']""",
                                 path.read_text()):
            if "%" not in match.group(1) and match.group(1) not in members:
                raise SystemExit(f"{path.name} references a missing resource: {match.group(1)}")
    DEST.parent.mkdir(parents=True, exist_ok=True)
    temporary = DEST.with_suffix(".tmp")
    with ZipFile(temporary, "w") as archive:
        # This source-only project declares no global GDScript classes.
        cache = ZipInfo(".godot/global_script_class_cache.cfg")
        cache.external_attr = 0o644 << 16
        archive.writestr(cache, "list=Array[Dictionary]([])\n", compress_type=ZIP_DEFLATED)
        for path in files:
            entry = ZipInfo(path.relative_to(PROJECT).as_posix())
            entry.external_attr = 0o644 << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)
    with ZipFile(temporary) as archive:
        broken = archive.testzip()
        if broken:
            raise SystemExit(f"ZIP CRC check failed: {broken}")
    os.replace(temporary, DEST)
    print(f"{DEST.relative_to(ROOT)}: {len(files)} source resources, {DEST.stat().st_size:,} bytes")

if __name__ == "__main__":
    main()
