import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from c4k import launcher
from c4k.layout import Layout
from c4k.package import APP, BUNDLE, COMMAND, launcher_files
from c4k.payload import HOOKS, LIBRARY, MANIFEST


class LauncherTests(unittest.TestCase):
    @unittest.skipUnless(os.name == "nt", "Windows launcher test")
    def test_controls_on_a_hidden_window(self):
        import tkinter as tk

        root = tk.Tk()
        root.withdraw()
        self.addCleanup(root.destroy)
        gui = launcher.Launcher(root, (3840, 2160))
        self.assertIn("59 × 33", gui.summary.get())
        self.assertIn("play", gui.buttons)
        gui.resolution.set("800x600")
        self.assertIn("11 × 8", gui.summary.get())
        gui.replace.set(True)
        gui.saves.set(True)
        with patch.object(launcher, "install") as install, patch.object(subprocess, "Popen") as run:
            gui.folder.set(str(Path.cwd()))
            gui.buttons["verify"].invoke()
            install.assert_called_once_with(Path.cwd(), [Layout(800, 600)], verify=True,
                                            standalone=False)
            self.assertIn("Verified", gui.status.get())
            gui.buttons["build"].invoke()
            install.assert_called_with(Path.cwd(), [Layout(800, 600)], replace=True,
                                       import_saves=True, standalone=False)
            gui.load_dll.set(False)
            self.assertIn("Clash4K-800x600-Standalone.exe", gui.summary.get())
            gui.buttons["verify"].invoke()
            install.assert_called_with(Path.cwd(), [Layout(800, 600)], verify=True, standalone=True)
            self.assertNotIn(".dll", gui.status.get())
            gui.resolution.set("801x601")
            gui.buttons["build"].invoke()
            self.assertIn("even", gui.status.get())
            gui.fit()
            self.assertEqual(gui.resolution.get(), "3840x2160")
            run.assert_not_called()
        self.assertFalse(root.winfo_viewable())

    def test_best_fit(self):
        for size, expected in (((800, 600), "800x600"), ((1367, 769), "1366x768"),
                               ((5120, 1440), "3840x1440"), ((7680, 4320), "3840x2160")):
            self.assertEqual(str(launcher.best_fit(*size)), expected)
        for size in ((799, 600), (800, 599), (0, 0), (640, 480)):
            with self.assertRaises(ValueError):
                launcher.best_fit(*size)

    def test_verify_ignores_write_options(self):
        with patch.object(launcher, "install") as install, patch.object(subprocess, "Popen") as run:
            launcher.run_action(".", "1280x720", "verify", replace=True, saves=True)
            install.assert_called_once_with(Path.cwd(), [Layout(1280, 720)], verify=True,
                                            standalone=False)
            run.assert_not_called()

    def test_play_starts_only_the_selected_copy_in_its_game_folder(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work).resolve()
            with (patch.object(launcher, "install") as install, patch.object(subprocess, "Popen") as run,
                  patch.object(sys, "platform", "win32")):
                with self.assertRaisesRegex(ValueError, "GFX3"):
                    launcher.run_action(work, "1920x1080", "play")
                install.assert_not_called()
                (folder / "DATA").mkdir()
                (folder / "DATA" / "GFX3.RES").touch()
                install.side_effect = ValueError("unrecognized file")
                with self.assertRaisesRegex(ValueError, "unrecognized"):
                    launcher.run_action(work, "1920x1080", "play")
                run.assert_not_called()
                install.side_effect = None
                launcher.run_action(work, "1920x1080", "play")
                run.assert_called_once_with([str(folder / "Clash4K-1920x1080.exe")], cwd=folder)
                launcher.run_action(work, "3840x2160", "play", standalone=True)
                run.assert_called_with([str(folder / "Clash4K-Standalone.exe")], cwd=folder)

    def test_reject_invalid_actions(self):
        with patch.object(launcher, "install") as install:
            for args in (("", "1920x1080", "build"), (".", "640x480", "build"),
                         (".", "1920x1080", "unknown")):
                with self.assertRaises(ValueError):
                    launcher.run_action(*args)
            install.assert_not_called()

    @unittest.skipUnless((BUNDLE / MANIFEST).is_file(), "Build the renderer first")
    def test_standalone_launcher_contains_only_the_mod(self):
        bundle = launcher_files()
        self.assertEqual(set(bundle), {COMMAND, APP})
        self.assertEqual(bundle, launcher_files())
        with tempfile.TemporaryDirectory() as work:
            app = Path(work) / APP
            app.write_bytes(bundle[APP])
            with ZipFile(app) as package:
                files = set(package.namelist())
                self.assertEqual({name for name in files if not name.startswith("c4k/")}, {
                    "__main__.py", COMMAND, "LICENSE", "build/" + HOOKS,
                    "build/" + MANIFEST, "build/" + LIBRARY})
                self.assertTrue(all(name.endswith(".py") for name in files if name.startswith("c4k/")))
            result = subprocess.run([sys.executable, "-I", "-B", str(app), "--list"],
                                    cwd=work, capture_output=True, text=True, check=True)
            self.assertIn("3840x2160", result.stdout)

    @unittest.skipUnless((BUNDLE / MANIFEST).is_file() and os.environ.get("CLASH_GAME"),
                         "Build the renderer and set CLASH_GAME for local GOG checks")
    def test_packaged_dry_run_from_an_unrelated_folder(self):
        with tempfile.TemporaryDirectory() as work:
            app = Path(work) / APP
            app.write_bytes(launcher_files()[APP])
            game = str(Path(os.environ["CLASH_GAME"]).resolve())
            subprocess.run([sys.executable, "-I", "-B", str(app), "--game", game,
                            "--dry-run", "--replace", "--launcher", "-r", "1920x1080"],
                           cwd=work, capture_output=True, text=True, check=True)
            result = subprocess.run([sys.executable, "-I", "-B", str(app), "--game", game,
                                     "--dry-run", "--standalone", "-r", "1920x1080"],
                                    cwd=work, capture_output=True, text=True, check=True)
            self.assertIn("Clash4K-1920x1080-Standalone.exe", result.stdout)
            self.assertNotIn("Clash4K.dll", result.stdout)
            self.assertEqual(list(Path(work).iterdir()), [app])
