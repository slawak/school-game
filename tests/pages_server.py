"""Serve the staged Pages artifact at the same subpath as production."""

from contextlib import contextmanager
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread


@contextmanager
def serve_pages(site):
    assert site.is_dir(), f"Missing staged site: {site}"
    with TemporaryDirectory() as root:
        (Path(root) / "school-game").symlink_to(site.resolve(), target_is_directory=True)
        handler = partial(SimpleHTTPRequestHandler, directory=root)
        with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            worker = Thread(target=server.serve_forever, daemon=True)
            worker.start()
            try:
                yield f"http://127.0.0.1:{server.server_port}/school-game/"
            finally:
                server.shutdown()
                worker.join()
