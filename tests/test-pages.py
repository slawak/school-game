"""Smoke-test the staged site as a project site, not at a domain root."""

from io import BytesIO
from pathlib import Path
from struct import unpack
import sys
from urllib.error import HTTPError
from urllib.request import urlopen
from zipfile import ZipFile

from pages_server import serve_pages


def get(url):
    with urlopen(url, timeout=5) as response:
        return response.headers.get_content_type(), response.read()


def smoke_test(base):
    _, landing = get(base)
    for path in ("./godot/", "./after-class-source.zip"):
        assert path.encode() in landing, f"Missing relative route {path}"

    _, godot = get(base + "godot/")
    assert b'<canvas id="canvas">' in godot and b'src="index.js"' in godot
    for asset, rel in (("index.icon.png", "icon"), ("index.apple-touch-icon.png", "apple-touch-icon")):
        assert f'rel="{rel}"'.encode() in landing and f'href="./godot/{asset}"'.encode() in landing
        assert f'rel="{rel}"'.encode() in godot and f'href="{asset}"'.encode() in godot
        mime, icon = get(base + "godot/" + asset)
        assert mime == "image/png" and icon.startswith(b"\x89PNG\r\n\x1a\n"), f"Invalid icon: {asset}"
        if rel == "apple-touch-icon":
            assert unpack(">II", icon[16:24]) == (180, 180), "Wrong Apple touch icon dimensions"
    mime, wasm = get(base + "godot/index.wasm")
    assert mime == "application/wasm" and wasm.startswith(b"\x00asm"), "No valid WebAssembly served"
    assert get(base + "godot/index.pck")[1].startswith(b"GDPC"), "No Godot game pack served"
    for asset in ("index.js", "index.png", "index.audio.worklet.js", "index.audio.position.worklet.js"):
        assert get(base + "godot/" + asset)[1], f"Missing Godot asset: {asset}"

    try:
        get(base + "play/")
    except HTTPError as error:
        assert error.code == 404, "Unexpected response at the retired Canvas edition route"
    else:
        raise AssertionError("The retired Canvas edition was published")

    _, source = get(base + "after-class-source.zip")
    with ZipFile(BytesIO(source)) as archive:
        assert archive.testzip() is None, "Corrupt source archive"
        assert not any(name.startswith("after-class/dist/play/") for name in archive.namelist())
        for member in (".gitignore", ".github/scripts/setup-godot.py", ".github/workflows/publish.yml",
                       "spec/README.md", "spec/mechanik.md", "spec/raeume.md", "spec/storyline.md", "spec/technik.md",
                       "AGENTS.md", "Makefile", "README.md", "game/project.godot", "game/classroom/classroom.tscn",
                       "game/art/icon.png", "tools/draw_icon.py",
                       "game/data/math.tres", "game/data/science.tres", "game/data/french.tres",
                       "game/data/german.tres"):
            assert f"after-class/{member}" in archive.namelist(), f"Missing source file: {member}"


def main(site):
    with serve_pages(site) as base:
        smoke_test(base)
    print("PASS Pages smoke test under /school-game/ (Godot and source archive)")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
