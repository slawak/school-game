"""Bundle the editable game, artwork, site files, test scripts and README."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "dist" / "after-class-source.zip"


def include(path):
    parts = path.relative_to(ROOT).parts
    if path.relative_to(ROOT).as_posix() in {
        ".gitignore", ".github/scripts/setup-godot.py", ".github/scripts/pages_snapshot.py",
        ".github/workflows/publish.yml",
    }:
        return True
    if any(p.startswith(".") or p in ("__pycache__", "node_modules") for p in parts):
        return False
    if path == OUT or path.suffix in {".tmp", ".pyc", ".zip", ".wasm", ".pck"}:
        return False
    return parts[0] in {"game", "dist", "launcher", "docs", "tests", "tools", "spec", "Makefile", "README.md", "AGENTS.md", "LICENSE"}


def main():
    files = sorted(p for p in ROOT.rglob("*") if p.is_file() and include(p))
    with ZipFile(OUT, "w", compression=ZIP_DEFLATED) as archive:
        for path in files:
            filename = "after-class/" + path.relative_to(ROOT).as_posix()
            info = ZipInfo(filename, (2026, 1, 1, 0, 0, 0))
            info.compress_type = ZIP_DEFLATED
            executable = path.suffix in {".sh", ".desktop"} or filename in {
                "after-class/launcher/launch.py", "after-class/launcher/install.py",
            }
            info.external_attr = (0o755 if executable else 0o644) << 16
            archive.writestr(info, path.read_bytes())
    print(f"{len(files)} source files in {OUT.name} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
