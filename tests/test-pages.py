"""Smoke-test the staged site as a project site, not at a domain root."""

from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from threading import Thread
from urllib.error import HTTPError
from urllib.request import urlopen
from zipfile import ZipFile


def get(url):
    with urlopen(url, timeout=5) as response:
        return response.headers.get_content_type(), response.read()


def smoke_test(base):
    _, landing = get(base)
    for path in ("./godot/", "./after-class-source.zip"):
        assert path.encode() in landing, f"Missing relative route {path}"

    _, godot = get(base + "godot/")
    assert b'<canvas id="canvas">' in godot and b'src="index.js"' in godot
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
        for member in ("Makefile", "README.md", "game/project.godot", "game/classroom/classroom.tscn",
                       "game/data/math.tres", "game/data/science.tres", "game/data/french.tres",
                       "game/data/german.tres"):
            assert f"after-class/{member}" in archive.namelist(), f"Missing source file: {member}"


def main(site):
    assert site.is_dir(), f"Missing staged site: {site}"
    with TemporaryDirectory() as root:
        (Path(root) / "school-game").symlink_to(site.resolve(), target_is_directory=True)
        handler = partial(SimpleHTTPRequestHandler, directory=root)
        with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            worker = Thread(target=server.serve_forever, daemon=True)
            worker.start()
            try:
                smoke_test(f"http://127.0.0.1:{server.server_port}/school-game/")
            finally:
                server.shutdown()
                worker.join()
    print("PASS Pages smoke test under /school-game/ (Godot and source archive)")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
