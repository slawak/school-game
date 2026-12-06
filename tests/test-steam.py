"""Verify Steam integration without touching the actual Steam library."""

import io
import os
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile
from zlib import crc32

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import steam_shortcut as steam


# A different game with the same title, custom options, non-UTF-8 data and a tag.
OTHER = (
    b"\x00" b"0\x00"
    b"\x02appid\x00\x01\x02\x03\x84"
    b"\x01AppName\x00After Class\x00"
    b'\x01Exe\x00"/somewhere/else/after-class"\x00'
    b"\x01LaunchOptions\x00--other\x00"
    b"\x01future\x00\xff\x00"
    b"\x00tags\x00\x01" b"0\x00Pinned\x00\x08"
    b"\x08"
)
LIBRARY = b"\x00shortcuts\x00" + OTHER + b"\x08\x08"


class SteamShortcutTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        self.steam_root = root / "Steam Root"
        self.config = self.steam_root / "userdata" / "123" / "config"
        self.config.mkdir(parents=True)
        self.shortcuts = self.config / "shortcuts.vdf"
        self.backup = self.config / "shortcuts.vdf.after-class.bak"
        self.exe = root / "Project With Spaces" / "build" / (
            "after-class.exe" if os.name == "nt" else "after-class"
        )
        self.archive = root / "desktop.zip"
        self.write_package(b"first build")
        # These tests may run with the actual client open.
        check = patch.object(steam, "check_steam_closed")
        self.check_closed = check.start()
        self.addCleanup(check.stop)

    def write_package(self, content):
        with ZipFile(self.archive, "w") as archive:
            archive.writestr(self.exe.name, content)
            archive.writestr(self.exe.with_suffix(".pck").name, b"game pack")
            archive.writestr("after-class.png", b"icon")

    def entries(self):
        root = steam.read_fields(io.BytesIO(self.shortcuts.read_bytes()))
        return [v for _, _, v in root[0][2]]

    def test_add_update_remove_preserves_other_shortcuts(self):
        self.shortcuts.write_bytes(LIBRARY)
        self.assertTrue(steam.update_shortcut(self.shortcuts, self.exe, self.archive))
        first = self.shortcuts.read_bytes()
        self.assertIn(OTHER, first)
        self.assertEqual(self.backup.read_bytes(), LIBRARY)
        self.assertEqual(self.exe.read_bytes(), b"first build")
        self.assertEqual(self.exe.with_suffix(".pck").read_bytes(), b"game pack")
        if os.name != "nt":
            self.assertTrue(os.access(self.exe, os.X_OK))

        self.assertEqual(len(self.entries()), 2)
        entry = self.entries()[1]
        fields = {key: value for _, key, value in entry}
        expected_exe = f'"{self.exe}"'.encode()
        expected_workdir = f'"{self.exe.parent}"' if os.name == "nt" else str(self.exe.parent)
        self.assertEqual(fields[b"AppName"], b"After Class")
        self.assertEqual(fields[b"Exe"], expected_exe)
        self.assertEqual(fields[b"StartDir"], expected_workdir.encode())
        self.assertEqual(fields[b"LaunchOptions"], b"-- --fullscreen --sound")
        self.assertEqual(fields[b"appid"], struct.pack("<I", crc32(expected_exe + b"After Class") | 0x80000000))
        icon = self.exe if os.name == "nt" else self.exe.with_name("after-class.png")
        self.assertEqual(fields[b"icon"], str(icon).encode())

        self.write_package(b"second build")
        self.assertFalse(steam.update_shortcut(self.shortcuts, self.exe, self.archive))
        self.assertEqual(self.shortcuts.read_bytes(), first)
        self.assertEqual(self.backup.read_bytes(), LIBRARY)
        self.assertEqual(self.exe.read_bytes(), b"second build")

        self.assertTrue(steam.update_shortcut(self.shortcuts, self.exe))
        self.assertEqual(self.shortcuts.read_bytes(), LIBRARY)
        self.assertEqual(self.backup.read_bytes(), first)
        self.assertTrue(self.exe.is_file())
        self.assertFalse(steam.update_shortcut(self.shortcuts, self.exe))

    def test_new_profile(self):
        self.assertFalse(steam.update_shortcut(self.shortcuts, self.exe))
        self.assertFalse(self.shortcuts.exists())
        self.assertTrue(steam.update_shortcut(self.shortcuts, self.exe, self.archive))
        self.assertFalse(self.backup.exists())
        self.assertEqual(len(self.entries()), 1)
        self.assertTrue(steam.update_shortcut(self.shortcuts, self.exe))
        self.assertEqual(self.shortcuts.read_bytes(), b"\x00shortcuts\x00\x08\x08")

    def test_profile_selection(self):
        self.assertEqual(steam.shortcuts_path(str(self.steam_root), ""), self.shortcuts)
        second = self.steam_root / "userdata" / "456" / "config"
        second.mkdir(parents=True)
        with self.assertRaisesRegex(ValueError, "STEAM_USER_ID.*123, 456"):
            steam.shortcuts_path(str(self.steam_root), "")
        self.assertEqual(steam.shortcuts_path(str(self.steam_root), "456"), second / "shortcuts.vdf")

    def test_failed_checks_leave_library_unchanged(self):
        self.shortcuts.write_bytes(LIBRARY)
        self.check_closed.side_effect = ValueError("Exit Steam completely")
        with self.assertRaisesRegex(ValueError, "Exit Steam"):
            steam.update_shortcut(self.shortcuts, self.exe, self.archive)
        self.assertEqual(self.shortcuts.read_bytes(), LIBRARY)
        self.assertFalse(self.exe.exists())
        self.check_closed.side_effect = None

        self.shortcuts.write_bytes(b"\x00shortcuts\x00")
        with self.assertRaisesRegex(ValueError, "Truncated"):
            steam.update_shortcut(self.shortcuts, self.exe)
        self.assertEqual(self.shortcuts.read_bytes(), b"\x00shortcuts\x00")
        self.assertFalse(self.backup.exists())


if __name__ == "__main__":
    unittest.main()
