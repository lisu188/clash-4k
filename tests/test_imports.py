import os
from pathlib import Path
import struct
from types import SimpleNamespace
import unittest

from c4k import imports as imp, pe


class RendererImports(unittest.TestCase):
    def setUp(self):
        data = bytearray(imp.IDATA + imp.SIZE)
        struct.pack_into("<II", data, imp.IMPORTS, imp.RVA, imp.USED)
        data[imp.IDATA:imp.IDATA + 180] = bytes(range(180))
        self.image = SimpleNamespace(data=data)

    def verify_imports(self, image):
        original = bytes(image.data[imp.IDATA:imp.IDATA + imp.USED])
        code = bytearray(b"abcde")
        slots = imp.bind_renderer(image, code)
        self.assertEqual(code[:8], b"abcde\0\0\0")
        data = image.data

        def pos(rva):
            self.assertTrue(imp.RVA <= rva < imp.RVA + imp.SIZE)
            return imp.IDATA + rva - imp.RVA

        def readonly(rva):
            at = rva - (pe.CODE - pe.BASE)
            self.assertTrue(8 <= at < len(code))
            return at

        def string(rva):
            start = readonly(rva)
            return code[start:code.index(0, start)].decode("ascii")

        self.assertEqual(original, data[imp.IDATA:imp.IDATA + imp.USED])
        at, size = struct.unpack_from("<II", data, imp.IMPORTS)
        self.assertEqual(size, 220)
        self.assertEqual(data[pos(at):pos(at) + 180], original[:180])
        self.assertEqual(data[pos(at) + 200:pos(at) + 220], bytes(20))
        lookup, timestamp, forward, name, iat = struct.unpack_from("<5I", data, pos(at) + 180)
        self.assertEqual((timestamp, forward, string(name)), (0, 0, "Clash4K.dll"))
        for i, symbol in enumerate(imp.API):
            info = pe.u32(code, readonly(lookup) + i * 4)
            self.assertEqual(info % 2, 0)
            self.assertEqual(code[readonly(info):readonly(info) + 2], bytes(2))
            self.assertEqual(info, pe.u32(data, pos(iat) + i * 4))
            self.assertEqual(string(info + 2), symbol)
            self.assertEqual(slots[symbol], pe.BASE + iat + i * 4)
        self.assertEqual(pe.u32(data, pos(iat) + len(slots) * 4), 0)
        self.assertEqual(pe.u32(code, readonly(lookup) + len(slots) * 4), 0)

    def test_import_layout(self):
        self.verify_imports(self.image)

    def test_unknown_data_and_double_link_rejected(self):
        self.image.data[-1] = 1
        with self.assertRaises(ValueError):
            imp.bind_renderer(self.image, bytearray())
        self.image.data[-1] = 0
        imp.bind_renderer(self.image, bytearray())
        with self.assertRaises(ValueError):
            imp.bind_renderer(self.image, bytearray())

    @unittest.skipUnless(os.environ.get("CLASH_GAME"), "Set CLASH_GAME for local GOG checks")
    def test_original_imports_retained(self):
        source = (Path(os.environ["CLASH_GAME"]) / "clash95.exe").read_bytes()
        self.verify_imports(pe.Image(source))
