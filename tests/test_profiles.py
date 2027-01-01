import json
import os
from pathlib import Path
import struct
import tempfile
import unittest

from c4k import imports, patch, pe
from c4k.layout import Layout, PRESETS
from c4k.link import dimensions, Renderer
from c4k.payload import HOOKS, LIBRARY, MANIFEST, Payload, manifest, verify_library

OUT = Path(__file__).resolve().parents[1] / "build"
BUILT = (OUT / MANIFEST).is_file()
GAME = os.environ.get("CLASH_GAME")


class ProfileTests(unittest.TestCase):
    def test_partial_rows_and_columns(self):
        for size in (*PRESETS, "802x602", "832x608", "3840x600", "800x2160"):
            with self.subTest(size=size):
                screen = Layout.parse(size)
                d = dimensions(screen)
                self.assertEqual(d["columns"] * 64 + d["partial_x"], screen.width - 64)
                self.assertEqual(d["rows"] * 64 + d["partial_y"], screen.height - 32)
                self.assertEqual(d["columns"] + bool(d["partial_x"]), d["visible_x"])
                self.assertEqual(d["rows"] + bool(d["partial_y"]), d["visible_y"])
                self.assertEqual(d["right_strip"] - d["canvas_start"], 640)
                self.assertEqual(d["slab"] + d["below"], screen.pixels)

    def test_bad_standalone_object(self):
        offsets = dict.fromkeys(imports.API, 0)
        for runtime in (None, {}, {"text": "ab", "exports": {}},
                        {"text": "", "exports": offsets},
                        {"text": "01", "exports": {**offsets, imports.API[0]: -1}}):
            obj = {"symbols": {}, "text": "", "runtime": runtime}
            with self.assertRaisesRegex(ValueError, "standalone"):
                Renderer(None, Layout(800, 600), obj, standalone=True)

    def test_reject_incomplete_or_wrong_library(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            with self.assertRaisesRegex(ValueError, "Missing"):
                Payload.load(folder)
            dll, hooks = bytes(1024), b"{}"
            (folder / MANIFEST).write_text(json.dumps(manifest(dll, hooks)))
            (folder / HOOKS).write_bytes(hooks)
            (folder / LIBRARY).write_bytes(b"modified")
            with self.assertRaisesRegex(ValueError, "match"):
                Payload.load(folder)
            (folder / LIBRARY).write_bytes(dll)
            with self.assertRaisesRegex(ValueError, "32-bit"):
                Payload.load(folder)

    @unittest.skipUnless(BUILT, "Build the renderer first")
    def test_require_the_export_table_and_real_code(self):
        dll = Payload.load(OUT).dll
        header = pe.u32(dll, 0x3C)
        optional = header + 24
        section = optional + struct.unpack_from("<H", dll, header + 20)[0]
        export = pe.u32(dll, optional + 96)
        count = struct.unpack_from("<H", dll, header + 6)[0]
        base = next(at for at in range(section, section + count * 40, 40)
                    if pe.u32(dll, at + 12) == export)
        table = pe.u32(dll, base + 20)
        addresses = table + pe.u32(dll, table + 28) - export
        ordinals = table + pe.u32(dll, table + 36) - export

        # The embedded object's offsets must identify exactly the same bytes
        # and functions as the DLL, regardless of DLL export ordinal ordering.
        obj = Payload.load(OUT).hooks["runtime"]
        raw = bytes.fromhex(obj["text"])
        text = next(at for at in range(section, section + count * 40, 40)
                    if dll[at:at + 8].rstrip(b"\0") == b".text")
        text_rva, text_pos = pe.u32(dll, text + 12), pe.u32(dll, text + 20)
        start = dll.index(raw)
        names = table + pe.u32(dll, table + 32) - export
        targets = {}
        for i in range(pe.u32(dll, table + 24)):
            name_at = table + pe.u32(dll, names + 4 * i) - export
            name = dll[name_at:dll.index(b"\0", name_at)].decode("ascii")
            ordinal = struct.unpack_from("<H", dll, ordinals + 2 * i)[0]
            target = pe.u32(dll, addresses + ordinal * 4)
            targets[name] = text_pos + target - text_rva - start
        self.assertEqual(targets, obj["exports"])

        for at, fmt, value in ((optional + 96, "I", 0), (table + 24, "I", 0),
                               (ordinals, "H", 0xFFFF), (addresses, "I", 0),
                               (addresses, "I", export), (addresses, "I", 0x7FFFFFFF)):
            with self.subTest(at=at, value=value):
                bad = bytearray(dll)
                struct.pack_into("<" + fmt, bad, at, value)
                for name in imports.API:
                    self.assertIn(name.encode("ascii") + b"\0", bad)
                with self.assertRaisesRegex(ValueError, "32-bit"):
                    verify_library(bad)

    @unittest.skipUnless(BUILT, "Build the renderer first")
    def test_payload_matches_renderer(self):
        bundle = Payload.load(OUT)
        self.assertIn("turn_prefix", bundle.hooks["symbols"])
        for entry in imports.API:
            self.assertIn(entry, bundle.hooks["fields"])
        for wrong in (bundle.dll[:200], bundle.dll.replace(b"\x4c\x01", b"\x64\x86"),
                      bundle.dll.replace(imports.API[0].encode("ascii"), b"bad")):
            with self.assertRaises(ValueError):
                verify_library(wrong)


@unittest.skipUnless(BUILT and GAME, "Build the renderer and set CLASH_GAME for local GOG checks")
class OriginalProfiles(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = (Path(GAME) / "clash95.exe").read_bytes()
        cls.payload = Payload.load(OUT)

    def test_standalone_copies_use_relocated_renderer_slots(self):
        hooks = self.payload.hooks
        raw = bytes.fromhex(hooks["runtime"]["text"])
        for size in ("800x600", "1366x768", "1920x1080", "3840x2160"):
            with self.subTest(size=size):
                out = patch.build(self.original, Layout.parse(size), hooks, standalone=True)
                self.assertEqual(pe.u32(out, pe.CHECKSUM), pe.checksum(out))
                pos = pe.u32(out, pe.SECTIONS + 7 * 40 + 20)
                code = out[pos:]
                base = pe.CODE + code.index(raw)
                self.assertNotIn(b"Clash4K.dll\0", out)
                for start, n in ((imports.IMPORTS, 8), (imports.IDATA, imports.SIZE)):
                    self.assertEqual(out[start:start+n], self.original[start:start+n])
                fields = pe.relocations(out)
                for name, offset in hooks["runtime"]["exports"].items():
                    for field in hooks["fields"][name]:
                        slot = pe.u32(code, field)
                        self.assertIn(pe.CODE + field, fields)
                        self.assertIn(slot, fields)
                        self.assertEqual(pe.u32(code, slot - pe.CODE), base + offset)

    def test_game_copies(self):
        for size in (*PRESETS, "802x602", "832x608"):
            with self.subTest(size=size):
                screen = Layout.parse(size)
                out = patch.build(self.original, screen, self.payload.hooks)
                self.assertEqual(pe.u32(out, pe.CHECKSUM), pe.checksum(out))
                self.assertIn(b"Clash4K.dll\0", out)
                self.assertIn(b"sv4k\\%d.dat\0", out)
                self.assertNotIn(b"save\\%d.dat\0", out)
                self.assertNotIn(b"options.cfg\0", out)
                self.assertIn(b"clash4k.rec\0", out)
                for va, expected in ((0x461AB2, screen.width), (0x461AAD, screen.height),
                                     (0x511D40, screen.width - 224), (0x511D44, screen.height - 80),
                                     (0x5181C0, screen.offset[0] + 159)):
                    self.assertEqual(pe.u32(out, pe.offset(va, 4)), expected)
                x, y = screen.offset
                rect = struct.unpack_from("<4I", out, pe.offset(0x519A00, 16))
                self.assertEqual(rect, (x, y, x + 640, y + 480))
                # Retain the old game's data caves and the read-only resources.
                for start, n in ((0x51B6D0, 208), (0x51BA00, 0x150), (0x4E9880, 144)):
                    pos = pe.offset(start, n)
                    self.assertEqual(out[pos:pos+n], self.original[pos:pos+n])
                raw = pe.u32(out, pe.SECTIONS + 6 * 40 + 20)
                self.assertEqual(out[raw:raw+0xA00], self.original[pe.RESOURCE:pe.RESOURCE+0xA00])
                pe.verify_game(self.original)

    def test_branches_and_rebased_pointers(self):
        image = pe.Image(self.original)
        screen = Layout(3840, 2160)
        renderer = Renderer(image, screen, self.payload.hooks)
        patch.adapters(image, renderer)
        output = renderer.finish()
        table = renderer.symbols["cursor_triples"]
        self.assertEqual(renderer.code[table:table + 216],
                         b"".join(image.read(0x519678 + 40 * i, 12) for i in range(18)))
        fields = pe.relocations(output)
        for va, name in ((0x418700, "redraw_hook_framed_full_entry"),
                         (0x447A74, "title_surface"), (0x422180, "castle_root_entry"),
                         (0x42F2F5, "battle_present")):
            displacement = struct.unpack_from("<i", output, pe.offset(va, 5) + 1)[0]
            self.assertEqual(va + 5 + displacement, renderer.address(name))
            self.assertNotIn(va + 1, fields)
        self.assertIn(0x435DAB, fields)
        for at in renderer.pointers:
            self.assertIn(pe.CODE + at, fields)
            pointer = pe.u32(renderer.code, at)
            self.assertLessEqual(pe.BASE, pointer)
            self.assertLess(pointer, pe.BASE + pe.u32(output, pe.OPTIONAL + 56))
        for at in self.payload.hooks["fields"]["relative"]:
            target = pe.CODE + at + 4 + struct.unpack_from("<i", renderer.code, at)[0]
            self.assertTrue(0x401000 <= target < 0x4E9A00)
            self.assertNotIn(pe.CODE + at, fields)
