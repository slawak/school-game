"""Exercise first publication, two simultaneous previews, stale runs and cleanup."""
import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / ".github/scripts"))
from pages_snapshot import GAME_ZIP, LAUNCHER_ZIP, assemble, eligible_pulls


class PagesSnapshots(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.temp = Path(tmp.name)
        self.state = self.temp / "state"
        self.state.mkdir()
        self.calls = 0

    def pr(self, number, sha, repository="owner/game", base="master"):
        return {"number": number, "title": f"Test #{number}", "base": {"ref": base},
                "head": {"ref": f"branch/{number}", "sha": sha, "repo": {"full_name": repository}}}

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
            if pr:
                (candidate_dir / GAME_ZIP).write_bytes(candidate.encode())
                (candidate_dir / LAUNCHER_ZIP).write_bytes(b"launcher")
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

    def test_stacked_native_assets_index_and_legacy_web_snapshot(self):
        # PR 1 was published by the preceding workflow, which stored only Web ZIPs.
        parent = self.pr(1, "parent")
        child = self.pr(2, "abc123", base="branch/1")
        grandchild = self.pr(3, "grand", base="branch/2")
        self.archive(self.state / "master.zip", "stable")
        (self.state / "previews").mkdir()
        self.archive(self.state / "previews/1.zip", "legacy")
        _, site = self.publish([grandchild, child, parent], child, "native test binary")
        self.assertEqual((site / "pr/1/index.html").read_text(), "legacy")
        self.assertFalse((site / "pr/1" / LAUNCHER_ZIP).exists())
        self.assertFalse((site / GAME_ZIP).exists())
        index = json.loads((site / "playtests.json").read_text())
        asset = f"pr/2/native/abc123/{GAME_ZIP}"
        self.assertEqual(index, {"schema": 1, "repository": "owner/game", "pull_requests": [{
            "number": 2, "title": "Test #2", "sha": "abc123", "size": len(b"native test binary"),
            "sha256": hashlib.sha256(b"native test binary").hexdigest(), "url": asset,
        }]})
        self.assertEqual((site / asset).read_bytes(), b"native test binary")
        self.assertEqual((site / "pr/2" / LAUNCHER_ZIP).read_bytes(), b"launcher")

        renamed = dict(child, title="Latest PR title")
        _, site = self.publish([parent, renamed], renamed)
        self.assertEqual(json.loads((site / "playtests.json").read_text())["pull_requests"][0]["title"], renamed["title"])
        updated = self.pr(2, "newsha", base="branch/1")
        self.publish([parent, updated], updated, "new native binary")
        _, site = self.publish([parent, updated], child, "late binary")
        entries = json.loads((site / "playtests.json").read_text())["pull_requests"]
        self.assertEqual([x["sha"] for x in entries], ["newsha"])
        self.assertEqual((site / entries[0]["url"]).read_bytes(), b"new native binary")
        self.assertFalse((site / asset).exists())
        # Parent closed: the branch stack no longer reaches the default branch.
        _, site = self.publish([updated, grandchild], parent)
        self.assertEqual(json.loads((site / "playtests.json").read_text())["pull_requests"], [])
        self.assertFalse((site / "pr/2").exists())
        self.assertFalse((self.state / "native/2").exists())

    def test_eligibility_handles_custom_default_forks_orphan_and_cycle(self):
        parent = self.pr(1, "one", base="main")
        child = self.pr(2, "two", base="branch/1")
        fork = self.pr(3, "outside", repository="outside/game", base="main")
        fork_child = self.pr(4, "four", base="branch/3")
        unrelated = self.pr(5, "five", base="master")
        cycles = [self.pr(6, "six", base="branch/7"), self.pr(7, "seven", base="branch/6")]
        self.assertEqual(set(eligible_pulls([[child, fork], [fork_child, unrelated, parent, *cycles]],
                                            "owner/game", "main")), {1, 2})

    def test_path_escape_is_rejected(self):
        from pages_snapshot import unpack_site
        for index, name in enumerate(("../escape", "pr/3/override", "native/override", "playtests.json", GAME_ZIP, LAUNCHER_ZIP, ".git/config", "/escape", "folder\\file")):
            with self.subTest(name=name):
                zip_path = self.temp / f"bad-{index}.zip"
                self.archive(zip_path, "marker", extra=name)
                with self.assertRaisesRegex(ValueError, "Unexpected Pages archive"):
                    unpack_site(zip_path, self.temp / f"output-{index}")


if __name__ == "__main__":
    unittest.main()
