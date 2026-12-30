"""Add an ordinary renderer import to the local game copy's PE32 .idata."""

import struct

from .pe import BASE, OPTIONAL, align

LIBRARY = "Clash4K.dll"
API = ("C4K_Frame_v1", "C4K_Margins_v1", "C4K_Trim_v1")
IMPORTS = OPTIONAL + 96 + 8
IDATA = 0xE8E00
RVA = 0xEA000
USED = 0x1288
SIZE = 0x1400
STOCK_COUNT = 9


def bind_renderer(image):
    """Reuse the verified padding after the original import names.

    All nine existing descriptors still point to their original tables. In
    particular the address slots called throughout AUTO never move. Append
    one descriptor, a terminator, two thunk arrays and the new names. Windows
    resolves these slots before entering the program.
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
    lookup = len(table)
    addresses = lookup + 4 * (len(API) + 1)
    table += bytes(8 * (len(API) + 1))
    library = len(table)
    table += LIBRARY.encode("ascii") + b"\0"
    struct.pack_into("<5I", table, STOCK_COUNT * 20, start + lookup, 0, 0,
                     start + library, start + addresses)
    slots = {}
    for i, symbol in enumerate(API):
        table += bytes(align(len(table), 2) - len(table))
        for at in (lookup, addresses):
            struct.pack_into("<I", table, at + i * 4, start + len(table))
        table += b"\0\0" + symbol.encode("ascii") + b"\0"
        slots[symbol] = BASE + start + addresses + i * 4
    if USED + len(table) > SIZE:
        raise ValueError("Renderer imports exceed the available .idata space.")
    data[IDATA + USED:IDATA + USED + len(table)] = table
    struct.pack_into("<II", data, IMPORTS, start, count * 20)
    return slots
