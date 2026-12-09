"""Exercise the launcher against isolated saves and deterministic GitHub responses."""
from contextlib import contextmanager
import hashlib
import io
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "launcher"))
import service


def archive(data, extra=None):
    output = io.BytesIO()
    with ZipFile(output, "w", compression=ZIP_DEFLATED) as bundle:
        bundle.writestr(service.EXE, b"native executable " + data)
        bundle.writestr(service.PACK, b"game data " + data)
        if extra is not None:
            bundle.writestr(extra, b"extra")
    return output.getvalue()


class ServiceTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        env = patch.dict(os.environ, {"XDG_DATA_HOME": str(self.root / "share"),
                                      "XDG_CONFIG_HOME": str(self.root / "config")})
        env.start()
        self.addCleanup(env.stop)
        self.project = service.OFFICIAL
        self.source = service.set_source(self.project)
        self.index_url = service.get_source().index
        self.pr_url = self.index_url.rsplit("/", 1)[0] + "/pr/2/native/linux.zip"
        self.release_url = "https://github.com/" + self.project + "/releases/download/v0.7.0/" + service.ASSET
        self.data = archive(b"old")
        self.deploy(self.data)

        def response(url, hosts, timeout):
            result = self.responses[url]
            if isinstance(result, Exception):
                raise result
            return io.BytesIO(result if isinstance(result, bytes) else json.dumps(result).encode())

        mocked = patch.object(service, "request", side_effect=response)
        self.request = mocked.start()
        self.addCleanup(mocked.stop)

    def deploy(self, data, commit="1"):
        digest = hashlib.sha256(data).hexdigest()
        self.api = "https://api.github.com/repos/" + self.project + "/releases/latest"
        self.responses = {
            self.api: {"tag_name": "v0.7.0", "assets": [{"name": service.ASSET, "size": len(data),
                      "digest": "sha256:" + digest, "browser_download_url": self.release_url}]},
            self.index_url: {"schema": 1, "repository": self.project, "pull_requests": [
                {"number": 2, "title": "New controls", "sha": commit * 40, "url": "pr/2/native/linux.zip",
                 "sha256": digest, "size": len(data)}]},
            self.release_url: data, self.pr_url: data,
        }

    @contextmanager
    def child_env(self):
        cwd = Path.cwd()
        try:
            with patch.object(service.os, "execve") as execute:
                yield execute
        finally:
            os.chdir(cwd)

    def test_select_download_update_offline_and_closed_pr(self):
        catalog = service.catalog()
        self.assertEqual(catalog["warning"], "")
        self.assertEqual([(i["id"], i["action"]) for i in catalog["entries"]],
                         [("release", "download"), ("pr-2", "download")])
        self.assertEqual(service.install("pr-2", self.project)["installed_version"], "11111111")
        path = service.slot(service.get_source(), "pr-2")

        def running():
            return path / service.active_build(path)["sha256"]

        first = running()
        self.assertTrue(os.access(first / service.EXE, os.X_OK))
        self.assertEqual((first / service.PACK).read_bytes(), b"game data old")
        interrupted = path / ".staging-killed"
        interrupted.mkdir()
        (interrupted / "partial.zip").write_bytes(b"interrupted transfer")
        fresh = archive(b"new")
        self.deploy(fresh, commit="2")
        self.assertEqual(service.catalog()["entries"][1]["action"], "update")
        self.responses[self.pr_url] = b"corrupt"
        with self.assertRaisesRegex(ValueError, "SHA-256"):
            service.install("pr-2", self.project)
        self.assertEqual(running(), first)
        self.assertFalse(interrupted.exists())
        self.responses[self.pr_url] = fresh
        service.install("pr-2", self.project)
        self.assertEqual((running() / service.PACK).read_bytes(), b"game data new")
        self.assertTrue((first / service.EXE).exists())

        self.request.reset_mock()
        rows = service.catalog(offline=True)["entries"]
        self.request.assert_not_called()
        self.assertEqual(rows[1]["action"], "play")
        self.assertEqual(rows[1]["installed_version"], "22222222")
        self.responses[self.api] = OSError("no Wi-Fi")
        self.responses[self.index_url]["pull_requests"] = []
        partial = service.catalog()
        self.assertIn("no Wi-Fi", partial["warning"])
        self.assertIn("installed only", partial["entries"][1]["title"])
        self.assertEqual(partial["entries"][1]["action"], "play")

    def test_release_uses_existing_save_and_pr_uses_own_save(self):
        service.catalog()
        old_home = os.environ["XDG_DATA_HOME"]
        for entry in ("release", "pr-2"):
            service.install(entry)
            with self.child_env() as execute:
                service.launch_game(entry, self.project)
                exe, argv, env = execute.call_args.args
                self.assertEqual(Path(argv[0]), exe)
                self.assertEqual(Path.cwd(), exe.parent)
                self.assertIn("--fullscreen", argv)
                save = env["XDG_DATA_HOME"]
                if entry == "release":
                    self.assertEqual(save, old_home)
                else:
                    self.assertEqual(Path(save), service.get_source().root / "saves" / entry)
        self.assertEqual(os.environ["XDG_DATA_HOME"], old_home)

    def test_config_and_repository_namespaces(self):
        service.catalog()
        service.install("release")
        service.set_source("Someone/SchoolGame", "https://builds.example.org/list.json")
        source = service.get_source()
        self.assertEqual(source.index, "https://builds.example.org/list.json")
        self.assertEqual(service.catalog(offline=True)["entries"], [])
        with self.assertRaisesRegex(ValueError, "source changed"):
            service.install("release", self.project)
        with self.assertRaisesRegex(ValueError, "source changed"):
            service.launch_game("release", self.project)
        with self.assertRaisesRegex(ValueError, "Download"):
            service.launch_game("release", source.repository)
        self.assertEqual(source.root, self.root / "share/after-class-launcher/repos/someone/schoolgame")
        self.assertEqual(service.Source("abc/abc.github.io").index, "https://abc.github.io/playtests.json")
        for bad in (("../bad", ""), ("org/..", ""), ("org/repo", "file:///tmp/manifest")):
            with self.assertRaises(ValueError):
                service.set_source(*bad)
        self.assertEqual(service.get_source(), source)
        with self.assertRaises(ValueError):
            service.install("../pr-2")

        self.project = source.repository
        self.index_url = source.index
        self.release_url = "https://github.com/Someone/SchoolGame/releases/download/v0.7.0/" + service.ASSET
        self.deploy(self.data)
        service.catalog()
        service.install("release")
        with self.child_env() as execute:
            service.launch_game("release", self.project)
            self.assertEqual(Path(execute.call_args.args[2]["XDG_DATA_HOME"]), source.root / "saves/release")

    def test_packaged_default_and_user_override(self):
        service.config_path().unlink()
        default = self.root / "default-source.ini"
        default.write_text("[source]\nrepository = another/fork\n", encoding="utf-8")
        with patch.object(service, "__file__", str(self.root / "service.py")):
            self.assertEqual(service.get_source().repository, "another/fork")
            service.set_source("custom/override")
            self.assertEqual(service.get_source().repository, "custom/override")

    def test_untrusted_or_incomplete_packages_preserve_install(self):
        self.deploy(self.data)
        service.catalog()
        service.install("pr-2")
        target = service.slot(service.get_source(), "pr-2")
        installed = service.active_build(target)
        symbolic = ZipInfo("LICENSE")
        symbolic.external_attr = (stat.S_IFLNK | 0o777) << 16
        for extra in ("../escape", "/absolute", "sub/file", symbolic):
            self.deploy(archive(b"unsafe", extra), "2")
            service.catalog()
            with self.assertRaises(ValueError):
                service.install("pr-2")
            self.assertEqual(service.active_build(target), installed)
        missing = io.BytesIO()
        with ZipFile(missing, "w") as bundle:
            bundle.writestr(service.EXE, b"no matching pack")
        self.deploy(missing.getvalue(), "3")
        service.catalog()
        with self.assertRaises(ValueError):
            service.install("pr-2")
        self.assertEqual(service.active_build(target), installed)

    def test_bad_index_cannot_select_another_source(self):
        index = self.responses[self.index_url]
        index["repository"] = "stranger/game"
        self.assertIn("does not match", service.catalog()["warning"])
        self.assertEqual([i["id"] for i in service.catalog()["entries"]], ["release"])
        index["repository"] = self.project
        index["pull_requests"][0]["url"] = "https://other.invalid/binary"
        self.assertIn("outside", service.catalog()["warning"])
        self.responses[self.api]["assets"][0]["digest"] = None
        self.assertIn("SHA-256", service.catalog()["warning"])
        with self.assertRaises(ValueError):
            service.Redirects({"github.com"}).redirect_request(None, None, 301, "", None, "http://github.com/evil")

    def test_install_while_in_use_is_rejected(self):
        service.catalog()
        path = service.slot(service.get_source(), "release")
        with service.locked(path, service.fcntl.LOCK_SH), self.assertRaisesRegex(ValueError, "in use"):
            service.install("release")


if __name__ == "__main__":
    unittest.main()
