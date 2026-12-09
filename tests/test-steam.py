"""Verify Steam integration without touching the actual Steam library."""

import importlib.util
import io
import os
import shutil
from pathlib import Path
import struct
import subprocess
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


@unittest.skipUnless(sys.platform == "linux", "Launcher installer targets Steam Deck / Linux")
class DeckMigrationTests(unittest.TestCase):
    def setUp(self):
        module = importlib.util.spec_from_file_location(
            "deck_installer", Path(__file__).resolve().parents[1] / "launcher" / "install.py"
        )
        self.installer = importlib.util.module_from_spec(module)
        module.loader.exec_module(self.installer)
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home = Path(temp.name) / "Deck With Spaces"
        self.package = home / "Extracted Launcher"
        self.package.mkdir(parents=True)
        for name in self.installer.RUNTIME_FILES:
            (self.package / name).write_bytes(name.encode())
        self.root = home / ".local/share/after-class-launcher"
        self.steamroot = home / ".local/share/Steam"
        self.config = self.steamroot / "userdata/123/config"
        self.config.mkdir(parents=True)
        self.vdf = self.config / "shortcuts.vdf"
        check = patch.object(steam, "check_steam_closed")
        self.check_closed = check.start()
        self.addCleanup(check.stop)

    def install(self, **kwargs):
        return self.installer.install(self.package, self.root, self.steamroot, **kwargs)

    def test_dolphin_shell_entry_runs_adjacent_installer_from_another_directory(self):
        launcher_source = Path(__file__).resolve().parents[1] / "launcher"
        entry = self.package / "Install Playtests.sh"
        shutil.copy2(launcher_source / entry.name, entry)
        (self.package / "install.py").write_text(
            'import sys\nfrom pathlib import Path\n'
            'Path(__file__).with_name("called").write_text(repr(sys.argv[1:]))\n'
        )
        subprocess.run([entry], cwd=self.config, check=True)
        self.assertEqual((self.package / "called").read_text(), "['--gui']")

    def test_existing_game_migrates_and_launcher_updates_in_place(self):
        legacy = self.root.parent / "working checkout/build/steam/linux/after-class-linux-x86_64"
        legacy.parent.mkdir(parents=True)
        legacy.write_bytes(b"old executable")
        save = self.root.parent / "godot/app_userdata/After Class/after_class.cfg"
        save.parent.mkdir(parents=True)
        save.write_bytes(b"existing campaign")
        self.vdf.write_bytes(steam.edit_shortcuts(LIBRARY, legacy, True))
        original = self.vdf.read_bytes()
        self.assertIn("After Class Playtests", self.install())
        self.assertEqual(self.vdf.with_name("shortcuts.vdf.after-class.bak").read_bytes(), original)
        exe = self.root / "app/launch.py"
        shortcut = self.vdf.read_bytes()
        entries = steam.read_fields(io.BytesIO(shortcut))[0][2]
        self.assertEqual(len(entries), 3)
        self.assertIn(OTHER, shortcut)
        # Compare the entire original legacy entry and custom fields after adding the launcher.
        self.assertEqual(entries[:2], steam.read_fields(io.BytesIO(original))[0][2])
        launcher = {key: value for _, key, value in entries[-1][2]}
        self.assertEqual(launcher[b"AppName"], b"After Class Playtests")
        self.assertEqual(launcher[b"Exe"], f'"{exe}"'.encode())
        self.assertEqual(launcher[b"LaunchOptions"], b"")
        self.assertEqual(launcher[b"icon"], str(exe.with_name("after-class.png")).encode())
        self.assertEqual(exe.read_bytes(), b"launch.py")
        self.assertTrue(os.access(exe, os.X_OK))
        self.assertTrue(os.access(exe.with_name("after-class-picker"), os.X_OK))
        old_payload = exe.resolve()
        self.install()
        self.assertEqual(exe.resolve(), old_payload)
        (self.package / "service.py").write_bytes(b"new helper")
        self.install()
        self.assertEqual(exe.with_name("service.py").read_bytes(), b"new helper")
        self.assertNotEqual(exe.resolve(), old_payload)
        self.assertEqual(old_payload.with_name("service.py").read_bytes(), b"service.py")
        self.assertEqual(self.vdf.read_bytes(), shortcut)
        self.assertEqual(legacy.read_bytes(), b"old executable")
        self.assertEqual(save.read_bytes(), b"existing campaign")

    def test_incomplete_or_interrupted_reinstall_preserves_whole_launcher(self):
        self.install()
        old = (self.root / "app").resolve()
        original = self.vdf.read_bytes()
        (self.package / "launch.py").write_bytes(b"new entrypoint")
        with patch.object(self.installer.shutil, "copyfile", side_effect=OSError("disk full")):
            with self.assertRaisesRegex(OSError, "disk full"):
                self.install()
        (self.package / "after-class-picker.pck").unlink()
        with self.assertRaisesRegex(ValueError, "Extract the entire launcher ZIP"):
            self.install()
        self.assertEqual((self.root / "app").resolve(), old)
        self.assertEqual((old / "launch.py").read_bytes(), b"launch.py")
        self.assertEqual(self.vdf.read_bytes(), original)

    def test_files_only_or_steam_open_do_not_edit_vdf(self):
        self.vdf.write_bytes(LIBRARY)
        self.check_closed.side_effect = steam.SteamRunning("Exit Steam completely")
        self.install(files_only=True)
        self.check_closed.assert_not_called()
        with self.assertRaisesRegex(ValueError, "Add a Non-Steam Game"):
            self.install()
        self.assertEqual(self.vdf.read_bytes(), LIBRARY)
        self.assertTrue((self.root / "app/launch.py").is_file())

    def test_choose_profile_without_writing_other_accounts(self):
        second = self.steamroot / "userdata/456/config"
        second.mkdir(parents=True)
        dialogs = self.installer.Dialogs()
        with patch.object(dialogs, "choose_account", return_value="456") as choose:
            self.install(dialogs=dialogs)
        self.assertEqual(set(choose.call_args.args[0]), {"123", "456"})
        self.assertFalse(self.vdf.exists())
        self.assertTrue((second / "shortcuts.vdf").is_file())


if __name__ == "__main__":
    unittest.main()
