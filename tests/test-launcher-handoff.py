"""Exercise the installed Steam entry point with a picker and game stand-in."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PICKER = '''#!/usr/bin/env python3
import os, sys
from pathlib import Path
assert Path(os.environ["AFTER_CLASS_LAUNCHER_SERVICE"]).is_file()
if os.environ["AFTER_CLASS_LAUNCHER_ERROR"]:
    Path("error").write_text(os.environ["AFTER_CLASS_LAUNCHER_ERROR"])
    sys.exit(0)
if "TEST_CHOICE" in os.environ:
    Path(os.environ["AFTER_CLASS_LAUNCHER_SELECTION"]).write_text(os.environ["TEST_CHOICE"])
sys.exit(int(os.environ.get("TEST_PICKER_STATUS", "0")))
'''
SERVICE = '''import os, sys
from pathlib import Path
def launch_game(entry_id, expected_repository=None):
    if expected_repository != "owner/repo":
        raise ValueError("Source changed")
    assert not any(Path(os.environ["TEST_SCRATCH"]).glob("after-class-picker-*"))
    script = 'import sys;from pathlib import Path;Path(sys.argv[1]).write_text(sys.argv[2])'
    os.execv(sys.executable, [sys.executable, "-c", script, str(Path(__file__).with_name("played")), entry_id])
'''


class HandoffTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.app = Path(temp.name) / "installation with spaces"
        self.app.mkdir()
        shutil.copyfile(ROOT / "launcher/launch.py", self.app / "launch.py")
        (self.app / "service.py").write_text(SERVICE)
        picker = self.app / "after-class-picker"
        picker.write_text(PICKER)
        picker.chmod(0o755)
        self.temp = Path(temp.name)

    def run_picker(self, **overrides):
        env = dict(os.environ, TMPDIR=str(self.temp), TEST_SCRATCH=str(self.temp))
        return subprocess.run([sys.executable, str(self.app / "launch.py")],
                              env=dict(env, **overrides), timeout=10).returncode

    def test_selected_game_replaces_picker_and_temp_files_are_removed(self):
        choice = json.dumps({"id": "pr-2", "repository": "owner/repo"})
        self.assertEqual(self.run_picker(TEST_CHOICE=choice), 0)
        self.assertEqual((self.app / "played").read_text(), "pr-2")
        self.assertEqual(list(self.temp.glob("after-class-picker-*")), [])

    def test_cancel_and_picker_failure_do_not_launch_a_game(self):
        self.assertEqual(self.run_picker(), 0)
        self.assertEqual(self.run_picker(TEST_PICKER_STATUS="3"), 3)
        self.assertFalse((self.app / "played").exists())

    def test_stale_source_or_invalid_selection_returns_to_picker(self):
        for choice in ('{"repository":"wrong/repo","id":"release"}', '["invalid"]'):
            with self.subTest(choice=choice):
                self.assertEqual(self.run_picker(TEST_CHOICE=choice), 0)
                self.assertIn("Could not start", (self.app / "error").read_text())
                self.assertFalse((self.app / "played").exists())


if __name__ == "__main__":
    unittest.main()
