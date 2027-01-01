"""Add an ordinary renderer import to the local game copy's PE32 .idata."""

import struct

from .pe import BASE, CODE, OPTIONAL, align

LIBRARY = "Clash4K.dll"
API = ("C4K_Frame_v1", "C4K_Margins_v1", "C4K_Trim_v1", "C4K_Camera_v1",
       "C4K_Project_v1", "C4K_Mouse_v1", "C4K_MapHit_v1", "C4K_Edges_v1",
       "C4K_Clip_v1", "C4K_Copy_v1", "C4K_Shade_v1",
       "C4K_Cursor_v1", "C4K_CursorAreas_v1", "C4K_Minimap_v1", "C4K_Canvas_v1")
IMPORTS = OPTIONAL + 96 + 8
IDATA = 0xE8E00
RVA = 0xEA000
USED = 0x1288
SIZE = 0x1400
STOCK_COUNT = 9


def bind_renderer(image, code):
    """Keep the Windows loader's writable address slots in .idata.

    All nine stock descriptors point to their original tables. The mod's
    lookup table and names follow the adapters in read-only memory. These
    are image-relative fields and need no HIGHLOW relocation.
    """
    data = image.data
    if (struct.unpack_from("<II", data, IMPORTS) != (RVA, USED)
            or any(data[IDATA + USED:IDATA + SIZE])
            or any(data[IDATA + STOCK_COUNT * 20:IDATA + (STOCK_COUNT + 1) * 20])):
        raise ValueError("Expected the original Clash import directory.")

    start = RVA + USED
    count = STOCK_COUNT + 2
    table = bytearray(count * 20)
    table[:STOCK_COUNT * 20] = data[IDATA:IDATA + STOCK_COUNT * 20]
    addresses = len(table)
    table += bytes(4 * (len(API) + 1))
    if USED + len(table) > SIZE:
        raise ValueError("Renderer slots exceed the available .idata space.")

    rva = CODE - BASE
    code += bytes(align(len(code), 4) - len(code))
    lookup = len(code)
    code += bytes(4 * (len(API) + 1))
    library = len(code)
    code += LIBRARY.encode("ascii") + b"\0"
    struct.pack_into("<5I", table, STOCK_COUNT * 20, rva + lookup, 0, 0,
                     rva + library, start + addresses)
    slots = {}
    for i, symbol in enumerate(API):
        code += bytes(align(len(code), 2) - len(code))
        struct.pack_into("<I", code, lookup + i * 4, rva + len(code))
        struct.pack_into("<I", table, addresses + i * 4, rva + len(code))
        code += b"\0\0" + symbol.encode("ascii") + b"\0"
        slots[symbol] = BASE + start + addresses + i * 4
    data[IDATA + USED:IDATA + USED + len(table)] = table
    struct.pack_into("<II", data, IMPORTS, start, count * 20)
    return slots
