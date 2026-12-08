"""Exercise first publication, two simultaneous previews, stale runs and cleanup."""
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / ".github/scripts"))
from pages_snapshot import assemble


class PagesSnapshots(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.temp = Path(tmp.name)
        self.state = self.temp / "state"
        self.state.mkdir()
        self.calls = 0

    def pr(self, number, sha, repository="owner/game"):
        return {"number": number, "head": {"sha": sha, "repo": {"full_name": repository}}, "base": {"ref": "master"}}

    def archive(self, location, content, extra=None):
        with ZipFile(location, "w") as archive:
            for name in ("index.html", "godot/index.html", "godot/index.wasm", "godot/index.pck", "after-class-source.zip"):
                archive.writestr(name, content)
            if extra:
                archive.writestr(extra, content)

    def publish(self, open_prs, pr=None, candidate=None, master="root1", source_sha="pr-merge", seed=None):
        self.calls += 1
        candidate_dir = self.temp / f"candidate-{self.calls}"
        candidate_dir.mkdir()
        output = self.temp / f"output-{self.calls}"
        if candidate:
            self.archive(candidate_dir / "candidate.zip", candidate)
        if seed:
            self.archive(candidate_dir / "seed.zip", seed)
            (candidate_dir / "seed.sha").write_text(seed)
        status = assemble(self.state, candidate_dir, output, "owner/game", master, [open_prs], pr, source_sha)
        return status, output

    def test_root_two_prs_update_close_and_stale_jobs(self):
        a = self.pr(3, "a1")
        b = self.pr(18, "b1")
        status, site = self.publish([a], a, "a1", seed="root1")
        self.assertEqual(status, (True, 3))
        self.assertEqual((site / "index.html").read_text(), "root1")
        self.assertEqual((site / "pr/3/godot/index.pck").read_text(), "a1")
        self.publish([a, b], b, "b1")
        new_a = self.pr(3, "a2")
        self.publish([new_a, b], new_a, "a2")
        status, site = self.publish([new_a, b], a, "outdated")
        self.assertEqual(status, (True, None))
        self.assertEqual((site / "pr/3/index.html").read_text(), "a2")
        _, site = self.publish([new_a, b], candidate="root2", master="root2", source_sha="root2")
        self.assertEqual((site / "pr/18/index.html").read_text(), "b1")
        _, site = self.publish([new_a, b], candidate="old root", master="root2", source_sha="root1")
        self.assertEqual((site / "index.html").read_text(), "root2")
        _, site = self.publish([b], new_a, master="root2")
        self.assertFalse((site / "pr/3").exists())
        _, site = self.publish([b], new_a, "finished after close", master="root2")
        self.assertFalse((site / "pr/3").exists())
        self.assertEqual((site / "index.html").read_text(), "root2")
        self.assertEqual((site / "pr/18/index.html").read_text(), "b1")

    def test_forks_and_obsolete_initial_runs_cannot_replace_the_root(self):
        fork = self.pr(40, "outside", repository="contributor/game")
        self.assertEqual(self.publish([fork], fork, "outside")[0], (False, None))
        a = self.pr(1, "a")
        with self.assertRaisesRegex(ValueError, "master moved"):
            self.publish([a], a, "a", seed="stale")

    def test_path_escape_is_rejected(self):
        from pages_snapshot import unpack_site
        for index, name in enumerate(("../escape", "pr/3/override", ".git/config", "/escape", "folder\\file")):
            with self.subTest(name=name):
                zip_path = self.temp / f"bad-{index}.zip"
                self.archive(zip_path, "marker", extra=name)
                with self.assertRaisesRegex(ValueError, "Unexpected Pages archive"):
                    unpack_site(zip_path, self.temp / f"output-{index}")


if __name__ == "__main__":
    unittest.main()
