import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from c4k.install import RECEIPT, install, publish
from c4k.layout import Layout
from c4k.payload import LIBRARY, Payload, digest
from c4k.pe import EXE_SHA256


class InstallTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.a, self.b = Layout(3840, 2160), Layout(1366, 768)
        self.source = self.root / "clash95.exe"
        self.source.write_bytes(b"fixture")
        (self.root / "options.cfg").write_bytes(b"original preferences")
        # These tests cover file ownership and publication with synthetic
        # products. The original-backed tests exercise the real linker.
        for mock in (patch("c4k.install.verify_game"),
                     patch.object(Payload, "load", return_value=Payload(b"renderer", {})),
                     patch("c4k.install.build", side_effect=lambda _, size, obj, standalone:
                           (("static " if standalone else "") + str(size)).encode())):
            mock.start()
            self.addCleanup(mock.stop)

    def test_batch_dry_run_and_reinstall(self):
        install(self.root, [self.a, self.b], dry_run=True)
        self.assertEqual(len(list(self.root.iterdir())), 2)
        install(self.root, [self.a, self.b])
        (self.root / "clash4k.cfg").write_bytes(b"my choices")
        install(self.root, [self.a, self.b], verify=True)
        install(self.root, [self.a])
        self.assertEqual((self.root / self.b.filename).read_bytes(), b"1366x768")
        self.assertEqual((self.root / "clash4k.cfg").read_bytes(), b"my choices")
        self.assertEqual((self.root / "options.cfg").read_bytes(), b"original preferences")
        self.assertEqual(self.source.read_bytes(), b"fixture")

    def test_standalone_is_independent_of_the_shared_dll(self):
        install(self.root, [self.a, self.b], standalone=True)
        self.assertFalse((self.root / LIBRARY).exists())
        self.assertEqual((self.root / "Clash4K-Standalone.exe").read_bytes(), b"static 3840x2160")
        other = self.root / "Clash4K-1366x768-Standalone.exe"
        self.assertEqual(other.read_bytes(), b"static 1366x768")
        install(self.root, [self.a, self.b])
        (self.root / LIBRARY).write_bytes(b"another build")
        install(self.root, [self.a, self.b], standalone=True, verify=True)
        install(self.root, [self.b], standalone=True, replace=True)
        self.assertEqual((self.root / LIBRARY).read_bytes(), b"another build")
        self.assertEqual((self.root / self.b.filename).read_bytes(), b"1366x768")
        other.write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "Preserving"):
            install(self.root, [self.b], standalone=True, replace=True)

    def test_verify_detects_missing_or_wrong_dll(self):
        install(self.root, [self.a])
        dll = self.root / LIBRARY
        dll.unlink()
        with self.assertRaisesRegex(ValueError, "missing"):
            install(self.root, [self.a], verify=True)
        self.assertFalse(dll.exists())
        dll.write_bytes(b"wrong")
        with self.assertRaisesRegex(ValueError, "different"):
            install(self.root, [self.a], verify=True)
        with self.assertRaisesRegex(ValueError, "Preserving"):
            install(self.root, [self.a], replace=True)

    def test_preflight_has_no_partial_effects(self):
        disputed = self.root / self.b.filename
        disputed.write_bytes(b"other program")
        with self.assertRaisesRegex(ValueError, "Preserving"):
            install(self.root, [self.a, self.b], replace=True)
        self.assertFalse((self.root / self.a.filename).exists())
        self.assertFalse((self.root / LIBRARY).exists())
        self.assertFalse((self.root / RECEIPT).exists())
        self.assertEqual(disputed.read_bytes(), b"other program")

    def test_explicit_upgrade_requires_known_hash(self):
        exe = self.root / self.a.filename
        exe.write_bytes(b"previous")
        old = {"original": EXE_SHA256, "files": {exe.name: digest(b"previous")}}
        (self.root / RECEIPT).write_text(json.dumps(old))
        with self.assertRaisesRegex(ValueError, "replace"):
            install(self.root, [self.a])
        install(self.root, [self.a], replace=True)
        self.assertEqual(exe.read_bytes(), b"3840x2160")
        exe.write_bytes(b"edited")
        with self.assertRaisesRegex(ValueError, "Preserving"):
            install(self.root, [self.a], replace=True)

    def test_restore_when_another_output_changes(self):
        exe = self.root / self.a.filename
        exe.write_bytes(b"old")
        changes = {LIBRARY: (None, b"dll"), exe.name: (digest(b"old"), b"new"),
                   "options.cfg": (None, b"collision")}
        with self.assertRaisesRegex(ValueError, "changed"):
            publish(self.root, changes, [self.root / "sv4k"])
        self.assertEqual(exe.read_bytes(), b"old")
        self.assertFalse((self.root / LIBRARY).exists())
        self.assertFalse((self.root / "sv4k").exists())
        self.assertFalse(list(self.root.glob(".clash4k-*")))

    def test_existing_slot_pair_is_not_mixed_with_an_import(self):
        source, target = self.root / "save", self.root / "sv4k"
        source.mkdir()
        target.mkdir()
        for name in ("0.dat", "0.fac", "10.dat", "10.fac", "1.dat.bak"):
            (source / name).write_bytes(name.encode())
        (target / "0.fac").write_bytes(b"mine")
        install(self.root, [self.a])
        self.assertFalse((target / "10.dat").exists())
        install(self.root, [self.a], import_saves=True)
        self.assertEqual((target / "0.fac").read_bytes(), b"mine")
        self.assertFalse((target / "0.dat").exists())
        self.assertFalse((target / "1.dat.bak").exists())
        self.assertEqual((target / "10.dat").read_bytes(), b"10.dat")
        self.assertEqual((target / "10.fac").read_bytes(), b"10.fac")
        self.assertFalse((target / "10.fac").samefile(source / "10.fac"))

    def test_optional_launcher_respects_verification_and_ownership(self):
        cmd = self.root / "Clash4K.cmd"
        app = self.root / "Clash4K.pyzw"
        products = {cmd.name: b"command", app.name: b"app"}
        with patch("c4k.install.launcher_files", return_value=products):
            install(self.root, [self.a], launcher=True, dry_run=True)
            self.assertFalse(cmd.exists() or app.exists())
            install(self.root, [self.a], launcher=True)
            install(self.root, [self.a], verify=True, launcher=True)
            app.write_bytes(b"edited")
            with self.assertRaisesRegex(ValueError, "different"):
                install(self.root, [self.a], verify=True, launcher=True)
            with self.assertRaisesRegex(ValueError, "Preserving"):
                install(self.root, [self.a], launcher=True, replace=True)
            self.assertEqual(app.read_bytes(), b"edited")
            self.assertEqual(cmd.read_bytes(), b"command")

    def test_reject_linked_destination(self):
        target = self.root / self.a.filename
        try:
            target.symlink_to(self.source)
        except OSError:
            self.skipTest("symlink creation unavailable")
        with self.assertRaisesRegex(ValueError, "plain file"):
            install(self.root, [self.a], replace=True)
        self.assertEqual(self.source.read_bytes(), b"fixture")
