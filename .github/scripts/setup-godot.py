"""Install the official Linux editor and the templates needed for CI."""

import argparse
import hashlib
import io
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen
from zipfile import ZipFile

VERSION = "4.7.2"
DOWNLOAD = f"https://godot-releases.nbg1.your-objectstorage.com/{VERSION}-stable/"
EDITOR = f"Godot_v{VERSION}-stable_linux.x86_64"
EDITOR_SHA256 = "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4"
WEB_TEMPLATES = {
    "web_nothreads_debug.zip": "08962aefef811b603541d7951ac67ef00413aad2d978855183c28adee98f626a",
    "web_nothreads_release.zip": "d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0",
}
DESKTOP_TEMPLATES = {
    "linux_release.x86_64": "d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63",
    "windows_release_x86_64.exe": "d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562",
    "macos.zip": "88df5e2e6fee99088699be66e6d42e4da4fb0c5619d054297d755a49558a4792",
}


class RemoteArchive(io.RawIOBase):
    """Let zipfile read the directory and selected entries via HTTP Range."""

    def __init__(self, url):
        self.url = url
        with urlopen(Request(url, method="HEAD"), timeout=30) as reply:
            self.size = int(reply.headers["Content-Length"])
        self.pos = 0

    def seekable(self):
        return True

    def seek(self, offset, whence=io.SEEK_SET):
        pos = (0, self.pos, self.size)[whence] + offset
        if pos < 0:
            raise OSError("Cannot seek before the start of the template archive")
        self.pos = pos
        return pos

    def tell(self):
        return self.pos

    def read(self, size=-1):
        available = max(0, self.size - self.pos)
        size = min(size, available) if size >= 0 else available
        if not size:
            return b""
        end = self.pos + size - 1
        span = f"{self.pos}-{end}"
        request = Request(self.url, headers={"Range": f"bytes={span}"})
        with urlopen(request, timeout=60) as reply:
            if reply.status != 206 or reply.headers.get("Content-Range") != f"bytes {span}/{self.size}":
                raise OSError("The Godot mirror did not honor the requested archive range")
            data = reply.read(size)
        if len(data) != size:
            raise OSError("Incomplete template archive range")
        self.pos += size
        return data


def copy_checked(source, destination, expected):
    with destination.open("wb") as output:
        shutil.copyfileobj(source, output, length=16 * 1024 * 1024)
    with destination.open("rb") as downloaded:
        checksum = hashlib.file_digest(downloaded, "sha256").hexdigest()
    if checksum != expected:
        raise ValueError(f"Checksum mismatch: {destination.name}")


def install(root, desktop=False, linux=False):
    editor_path = root / "bin" / "godot"
    template_path = root / "share" / "godot" / "export_templates" / f"{VERSION}.stable"
    editor_path.parent.mkdir(parents=True, exist_ok=True)
    template_path.mkdir(parents=True, exist_ok=True)

    with TemporaryDirectory() as tmp:
        editor_zip = Path(tmp) / f"{EDITOR}.zip"
        print(f"Downloading Godot {VERSION} Linux x86_64", flush=True)
        with urlopen(DOWNLOAD + editor_zip.name, timeout=60) as source:
            copy_checked(source, editor_zip, EDITOR_SHA256)
        with ZipFile(editor_zip) as archive, archive.open(EDITOR) as source, editor_path.open("wb") as output:
            shutil.copyfileobj(source, output)
        editor_path.chmod(0o755)

        # Fetch only the necessary entries from the full multi-platform archive.
        archive_url = DOWNLOAD + f"Godot_v{VERSION}-stable_export_templates.tpz"
        templates = dict(WEB_TEMPLATES)
        if desktop:
            templates.update(DESKTOP_TEMPLATES)
        elif linux:
            templates["linux_release.x86_64"] = DESKTOP_TEMPLATES["linux_release.x86_64"]
        with RemoteArchive(archive_url) as remote, ZipFile(remote) as archive:
            for name, checksum in templates.items():
                print(f"Downloading {name}", flush=True)
                staged = Path(tmp) / name
                with archive.open(f"templates/{name}") as source:
                    copy_checked(source, staged, checksum)
                shutil.copyfile(staged, template_path / name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--desktop", action="store_true", help="also install desktop release templates")
    parser.add_argument("--linux", action="store_true", help="also install just the native Linux release template")
    args = parser.parse_args()
    install(args.root, desktop=args.desktop, linux=args.linux)
