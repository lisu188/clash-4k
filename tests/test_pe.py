import ctypes
import os
from pathlib import Path
import struct
import unittest

from c4k import pe
from c4k.layout import Layout, DEFAULT, PRESETS


class LayoutTests(unittest.TestCase):
    def test_native_tiles(self):
        for size in PRESETS:
            layout = Layout.parse(size)
            self.assertEqual(str(layout), size)
            x, y = layout.offset
            self.assertEqual((640 + x * 2, 480 + y * 2), (layout.width, layout.height))
            for pixels, count, cells in zip((layout.width - 64, layout.height - 32),
                                             layout.tiles, layout.visible):
                self.assertEqual(count, pixels // 64)
                self.assertLess((cells - 1) * 64, pixels)
                self.assertGreaterEqual(cells * 64, pixels)
        self.assertEqual(Layout.parse(DEFAULT).tiles, (59, 33))
        self.assertEqual(Layout.parse(DEFAULT).visible, (59, 34))
        self.assertEqual(Layout.parse("1920x1080").visible, (29, 17))

    def test_names_and_bounds(self):
        self.assertEqual(Layout.parse(DEFAULT).filename, "Clash4K.exe")
        self.assertEqual(Layout.parse("1366X768").filename, "Clash4K-1366x768.exe")
        for value in ("800x599", "0x0", "800x601", "799x768", "3842x2160", "800x2162",
                      "0820x600", "1920x1080.exe", "3840x2160\n", "a", "800 x 600"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                Layout.parse(value)
        with self.assertRaises(ValueError):
            Layout(1920.0, 1080)


class LinkerTests(unittest.TestCase):
    def test_known_game_required(self):
        for data in (b"MZ", bytes(pe.EXE_SIZE)):
            with self.assertRaisesRegex(ValueError, "original English GOG"):
                pe.Image(data)

    def test_whole_field_within_one_section(self):
        self.assertEqual(pe.offset(0x401000, 1), 1024)
        self.assertEqual(pe.offset(0x4EC000, 1), 0xEA200)
        for va, size in ((0x4E99FF, 2), (0x401000, 0), (0x400000, 4), (0x51D000, 1)):
            with self.assertRaises(ValueError):
                pe.offset(va, size)

    def test_relocation_padding_and_rejection(self):
        fields = {0x401023, 0x401038, 0x401FFF, 0x403800}
        table = pe.blocks(fields)
        self.assertEqual(len(table), 28)
        data = bytearray(pe.RELOC) + table
        struct.pack_into("<II", data, pe.DIRECTORY, 0x150000, len(table))
        self.assertEqual(pe.relocations(data), fields)
        with self.assertRaisesRegex(ValueError, "overlapping"):
            pe.blocks({0x401023, 0x401026})
        struct.pack_into("<I", data, pe.RELOC + 4, 0)
        with self.assertRaisesRegex(ValueError, "block"):
            pe.relocations(data)


@unittest.skipUnless(os.environ.get("CLASH_GAME"), "Set CLASH_GAME for local GOG checks")
class GameTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.src = (Path(os.environ["CLASH_GAME"]) / "clash95.exe").read_bytes()

    def test_refuse_split_fixups_and_overlap(self):
        image = pe.Image(self.src)
        with self.assertRaisesRegex(ValueError, "Split"):
            image.edit(0x401023, b"\x90")
        with self.assertRaisesRegex(ValueError, "Unexpected"):
            image.constant(0x404664, 512, 1080)
        image.constant(0x404664, 480, 1080)
        with self.assertRaisesRegex(ValueError, "Overlapping"):
            image.edit(0x404665, b"\0")
        self.assertEqual(image.read(0x404664, 4), struct.pack("<I", 480))

    def test_section_growth(self):
        image = pe.Image(self.src)
        self.assertEqual(len(image.fields), 32435)
        # Exercise .reloc growth across a disk-sector boundary.
        pointers = list(range(0, 2048, 4))
        output = image.finish(struct.pack("<I", pe.BASE) * len(pointers), pointers, 0x5000)
        self.assertEqual(len(pe.relocations(output)), 32435 + len(pointers))
        self.assertEqual(pe.u32(output, pe.OPTIONAL + 56), 0x168000)
        resource = pe.u32(output, pe.SECTIONS + 6 * 40 + 20)
        self.assertGreater(resource, pe.RESOURCE)
        self.assertEqual(output[resource:resource + 0xA00], self.src[pe.RESOURCE:])
        self.assertEqual(output[1024:pe.RELOC], self.src[1024:pe.RELOC])
        self.assertEqual(pe.u32(output, pe.CHECKSUM), pe.checksum(output))
        if os.name == "nt":
            old, new = ctypes.c_uint32(), ctypes.c_uint32()
            api = ctypes.WinDLL("imagehlp").CheckSumMappedFile
            api.restype = ctypes.c_void_p
            self.assertTrue(api(output, len(output), ctypes.byref(old), ctypes.byref(new)))
            self.assertEqual(new.value, old.value)
            self.assertEqual(new.value, pe.checksum(output))
        pe.verify_game(self.src)
