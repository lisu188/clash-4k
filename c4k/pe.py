"""Link one display profile into the verified Watcom PE32 image.

Addresses in the source are preferred virtual addresses, including the image
base. Only AUTO and DGROUP receive in-place changes. Keep each absolute
operand and its loader relocation together, including unaligned operands.
"""

from array import array
from collections import defaultdict
import hashlib
import struct

EXE_SIZE = 1_232_384
EXE_SHA256 = "500055d77d03d514e8d3168506bd10f67cd8569bcc450604ff8192f46cdaf3ae"
BASE = 0x400000
CODE = 0x562000  # immediately after the last page of .rsrc
OPTIONAL = 0x88
SECTIONS = 0x168
RELOC = 0x11BC00
RESOURCE = 0x12C400
DIRECTORY = OPTIONAL + 96 + 5 * 8
CHECKSUM = OPTIONAL + 64


def verify_game(data):
    if len(data) != EXE_SIZE or hashlib.sha256(data).hexdigest() != EXE_SHA256:
        raise ValueError(f"Expected original English GOG clash95.exe (SHA-256 {EXE_SHA256}).")


def align(n, step):
    return (n + step - 1) & -step


def offset(va, length):
    for start, size, pos in ((0x401000, 0xE8A00, 0x400), (0x4EC000, 0x30E00, 0xEA200)):
        if start <= va and 0 < length <= start + size - va:
            return pos + va - start
    raise ValueError(f"Unmapped patch at {va:#x} ({length} bytes)")


def u32(data, index):
    return struct.unpack_from("<I", data, index)[0]


def relocations(data):
    """Expand the existing .reloc blocks to absolute operand locations."""
    rva, size = struct.unpack_from("<II", data, DIRECTORY)
    if rva != 0x150000 or not 0 < size <= 0x11000:
        raise ValueError("Unexpected relocation directory.")
    pos, end = RELOC, RELOC + size
    fields = set()
    while pos < end:
        page, count = struct.unpack_from("<II", data, pos)
        if page & 4095 or count < 8 or count % 4 or pos + count > end:
            raise ValueError("Invalid relocation block.")
        for (word,) in struct.iter_unpack("<H", data[pos + 8:pos + count]):
            if word >> 12 == 0:
                continue
            va = BASE + page + (word & 4095)
            if word >> 12 != 3 or va in fields:
                raise ValueError(f"Invalid HIGHLOW at {va:#x}")
            fields.add(va)
        pos += count
    return fields


def blocks(fields):
    pages = defaultdict(list)
    previous = 0
    for va in sorted(fields):
        if va < previous + 4 or va < BASE:
            raise ValueError(f"Invalid overlapping HIGHLOW at {va:#x}")
        pages[(va - BASE) & ~4095].append(0x3000 | (va & 4095))
        previous = va
    result = bytearray()
    for page, words in pages.items():
        if len(words) % 2:
            words.append(0)
        result += struct.pack(f"<II{len(words)}H", page, 8 + 2 * len(words), *words)
    return result


def checksum(data):
    words = array("H", data)
    if struct.pack("=H", 1) != b"\x01\x00":
        words.byteswap()
    words[CHECKSUM // 2] = words[CHECKSUM // 2 + 1] = 0
    total = sum(words)
    while total > 65535:
        total = (total & 65535) + (total >> 16)
    return total + len(data)


class Image:
    def __init__(self, original):
        verify_game(original)
        self.original = original
        self.data = bytearray(original)
        self.fields = relocations(original)
        self.changed = set()

    def read(self, va, length):
        pos = offset(va, length)
        return self.original[pos:pos + length]

    def edit(self, va, replacement, expected=None, *, pointers=()):
        """Replace one complete field or instruction span, retiring its old fixups."""
        size = len(replacement)
        pos = offset(va, size)
        if expected is not None and self.read(va, size) != expected:
            raise ValueError(f"Unexpected instruction or value at {va:#x}")
        span = range(va, va + size)
        if not self.changed.isdisjoint(span):
            raise ValueError(f"Overlapping change at {va:#x}")
        old = self.fields.intersection(range(va - 3, va + size))
        if any(field < va or field + 4 > va + size for field in old):
            raise ValueError(f"Split loader operand at {va:#x}")
        if any(p < 0 or p + 4 > size for p in pointers):
            raise ValueError(f"Missing pointer at {va:#x}")
        self.fields.difference_update(old)
        self.fields.update(va + p for p in pointers)
        self.changed.update(span)
        self.data[pos:pos + size] = replacement

    def constant(self, va, before, after, fmt="I"):
        self.edit(va, struct.pack("<" + fmt, after), struct.pack("<" + fmt, before))

    def branch(self, va, dest, length=5, *, call=False, expected=None):
        if length < 5:
            raise ValueError("Short branch reservation.")
        inst = struct.pack("<Bi", 0xE8 if call else 0xE9, dest - va - 5)
        self.edit(va, inst.ljust(length, b"\x90"), expected)

    def finish(self, code, pointers, bss_size):
        data = self.data
        if not code or not 0 < bss_size < 0x4000000:
            raise ValueError("Invalid display section sizes.")
        for at in pointers:
            if not 0 <= at <= len(code) - 4:
                raise ValueError("Code relocation falls outside its section.")
            self.fields.add(CODE + at)

        # The Watcom linker left room between .reloc and the next virtual
        # page. Grow the table on disk, keeping the resource RVA unchanged.
        table = blocks(self.fields)
        size = max(RESOURCE - RELOC, align(len(table), 512))
        if size > 0x11000:
            raise ValueError("The relocation table would overlap the resources.")
        growth = size - (RESOURCE - RELOC)
        data[RELOC:RESOURCE] = table.ljust(size, b"\0")
        struct.pack_into("<I", data, DIRECTORY + 4, len(table))
        struct.pack_into("<I", data, SECTIONS + 5 * 40 + 16, size)
        struct.pack_into("<I", data, SECTIONS + 6 * 40 + 20, RESOURCE + growth)

        def section(index, name, va, extent, raw, pos, flags):
            struct.pack_into("<8sIIII12xI", data, SECTIONS + 40 * index,
                             name, extent, va - BASE, raw, pos, flags)

        raw = align(len(code), 512)
        state = CODE + align(len(code), 4096)
        end = state + align(bss_size, 4096)
        section(7, b".c4text", CODE, len(code), raw, len(data), 0x60000020)
        section(8, b".c4data", state, bss_size, 0, 0, 0xC0000080)
        data += code.ljust(raw, b"\0")
        struct.pack_into("<H", data, 0x76, 9)
        for field, add in ((4, raw), (8, growth), (12, bss_size)):
            pos = OPTIONAL + field
            struct.pack_into("<I", data, pos, u32(data, pos) + add)
        struct.pack_into("<I", data, OPTIONAL + 56, end - BASE)
        struct.pack_into("<I", data, CHECKSUM, checksum(data))
        if relocations(data) != self.fields:
            raise ValueError("The output relocation table did not round-trip.")
        return bytes(data)
