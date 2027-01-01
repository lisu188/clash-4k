"""Link the portable display object and the verified local drawing routines."""

import struct

from .imports import API, bind_renderer
from .pe import BASE, CODE, align, u32


def write32(data, at, value):
    struct.pack_into("<I", data, at, value & 0xFFFFFFFF)


def dimensions(layout):
    w, h = layout.width, layout.height
    x, y = layout.offset
    c, r = layout.tiles
    vc, vr = layout.visible
    return dict(width=w, height=h, origin_x=x, origin_y=y, columns=c, rows=r,
                visible_x=vc, visible_y=vr, partial_x=(w - 64) % 64, partial_y=(h - 32) % 64,
                negative_w=-w,
                surface=w | (h << 16), pixels=w * h, dwords=w * h // 4,
                max_buffer=0x7FFFFFFF - w * h, remaining_width=w - x,
                slab=w * y, below=w * (h - y), canvas_start=w * y + x,
                right_strip=w * y + w - x)


class Renderer:
    def __init__(self, image, layout, obj, *, standalone=False):
        self.code = bytearray.fromhex(obj["text"])
        self.symbols = obj["symbols"]
        self.pointers = set()
        self.image = image
        self.layout = layout
        self.bss = 4096 + 2 * layout.pixels
        imports = self._standalone(obj) if standalone else bind_renderer(image, self.code)
        state = CODE + align(len(self.code), 4096)
        addresses = {".text": CODE, "IMAGE": BASE, "STATE": state,
                     "SHADED": state + 4096 + layout.pixels, **imports}
        values = {**dimensions(layout), **addresses, "relative": -CODE}
        for name, offsets in obj["fields"].items():
            for at in offsets:
                if name in ("width16", "height16"):
                    addend = struct.unpack_from("<h", self.code, at)[0]
                    struct.pack_into("<H", self.code, at, addend + values[name[:-2]])
                else:
                    write32(self.code, at, u32(self.code, at) + values[name])
                    if name in addresses:
                        self.pointers.add(at)
        self._cursor_ranges()
        self._surface_table()
        self._draw_routines()

    def _standalone(self, obj):
        """Link our freestanding C++ object and a read-only table of entry points.

        Both builds call the same cdecl functions. Here the loader relocates
        the entries with the game and the original .idata remains unchanged.
        """
        try:
            runtime = obj["runtime"]
            text = bytes.fromhex(runtime["text"])
            exports = runtime["exports"]
            if (not isinstance(exports, dict) or set(exports) != set(API) or
                    any(type(v) is not int or not 0 <= v < len(text) for v in exports.values())):
                raise ValueError
        except (KeyError, ValueError, TypeError) as error:
            raise ValueError("Missing or invalid standalone renderer. Rebuild the bundle.") from error

        self.code += bytes(align(len(self.code), 16) - len(self.code))
        base = CODE + len(self.code)
        self.code += text
        self.code += bytes(align(len(self.code), 4) - len(self.code))
        slots = {}
        for name in API:
            slots[name] = CODE + len(self.code)
            self.pointers.add(len(self.code))
            self.code += struct.pack("<I", base + exports[name])
        return slots

    def address(self, name):
        return CODE + self.symbols[name]

    def _reserve(self, name, size):
        pos = self.symbols[name]
        if pos < 0 or pos + size > len(self.code) or any(self.code[pos:pos + size]):
            raise ValueError(f"Bad reservation for {name}.")
        return pos

    def _cursor_ranges(self):
        """Keep the original frame range and delay for each of the 18 cursors."""
        at = self._reserve("cursor_triples", 18 * 12)
        for i in range(18):
            self.code[at:at + 12] = self.image.read(0x519678 + 40 * i, 12)
            at += 12

    def _surface_table(self):
        # Use the installed memory surface's own dispatch table. Replace only
        # the primitives that may cross the visible edge of a boundary tile.
        at = self._reserve("clip_table", 80)
        table = self.image.read(0x50EE24, 80)
        adapters = {5: "line", 6: "outline", 7: "fill", 13: "sprite"}
        for i, (routine,) in enumerate(struct.iter_unpack("<I", table)):
            if i in adapters:
                routine = self.address("clipping_" + adapters[i])
            if routine:
                write32(self.code, at + i * 4, routine)
                self.pointers.add(at + i * 4)

    def _copy(self, name, start, length, calls, omit=None):
        """Reuse only a local drawing span. Preserve its branches and loader fields."""
        at = self._reserve(name, length)
        chunk = self.image.read(start, length)
        self.code[at:at + length] = chunk
        for site in self.image.fields.intersection(range(start, start + length)):
            self.pointers.add(at + site - start)
        for pos in calls:
            if chunk[pos] != 0xE8:
                raise ValueError(f"Missing draw call at {start + pos:#x}")
            if pos == omit:
                self.code[at + pos:at + pos + 5] = b"\x90" * 5
            else:
                displacement = u32(chunk, pos + 1) + start - (CODE + at)
                write32(self.code, at + pos + 1, displacement)
        return at

    def _draw_routines(self):
        w, h = self.layout.width, self.layout.height

        def translate(at, offsets, delta):
            for i in offsets:
                write32(self.code, at + i, u32(self.code, at + i) + delta)

        banner = self._copy("turn_prefix", 0x40A600, 0x12B,
                            (0x28, 0x77, 0xAC, 0xDC, 0xFD, 0x123))
        translate(banner, (0x45, 0x87, 0xD3, 0xD8, 0x11F), w - 640)
        translate(banner, (0x38, 0x94, 0xCE, 0x11A), h - 480)

        # The adapter has already installed font 7. Avoid a second lazy load.
        start = 0x42355A
        army = self._copy("portrait_suffix", start, 0x1BB,
                          (0x0A, 0x74, 0xC3, 0xF3, 0x139, 0x17D), omit=0xF3)
        translate(army, (0x23, 0x84, 0xE4, 0x129, 0x195), h - 482)
        translate(army, (0x30,), 3)
        for va in (0x4235EA, 0x423642, 0x42367F, 0x42368F, 0x4236C2):
            self.code[army + va - start + 2] += 3

    def finish(self):
        return self.image.finish(self.code, self.pointers, self.bss)
