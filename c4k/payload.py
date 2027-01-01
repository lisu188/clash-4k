"""Read the matched x86 DLL and host adapter object from one build."""

from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import struct

from .imports import API, LIBRARY
from .pe import u32

HOOKS = "hooks.json"
MANIFEST = "renderer.json"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def manifest(dll, hooks):
    return {"version": 1, LIBRARY: digest(dll), HOOKS: digest(hooks)}


def _renderer_exports(data):
    """Read the actual PE32 name and ordinal tables without loading a DLL."""
    def word(at):
        return struct.unpack_from("<H", data, at)[0]

    pe = u32(data, 0x3C)
    optional = pe + 24
    size = word(pe + 20)
    if (data[:2] != b"MZ" or data[pe:pe + 6] != b"PE\0\0\x4c\x01"
            or word(pe + 22) & 0x2002 != 0x2002 or word(optional) != 0x10B
            or size < 104 or not u32(data, optional + 92)):
        raise ValueError("Invalid PE32 DLL headers.")

    sections = []
    for i in range(word(pe + 6)):
        at = optional + size + 40 * i
        extent, rva, raw, start, flags = struct.unpack_from("<4I12xI", data, at + 8)
        if start + raw > len(data):
            raise ValueError("Truncated DLL section.")
        sections.append((rva, min(extent or raw, raw), start, flags))

    def locate(rva, count, access=0x40000000):
        for base, extent, start, flags in sections:
            if base <= rva and rva + count <= base + extent and flags & access == access:
                return start + rva - base
        raise ValueError("Unmapped DLL field.")

    export_rva, extent = struct.unpack_from("<II", data, optional + 96)
    if extent < 40:
        raise ValueError("Missing renderer exports.")
    table = locate(export_rva, extent)
    nfunc, nname, funcs, names, ordinals = struct.unpack_from("<5I", data, table + 20)
    funcs = locate(funcs, 4 * nfunc)
    names = locate(names, 4 * nname)
    ordinals = locate(ordinals, 2 * nname)
    exports = set()
    previous = b""
    for i in range(nname):
        ordinal = word(ordinals + 2 * i)
        if ordinal >= nfunc:
            raise ValueError("Invalid DLL ordinal.")
        target = u32(data, funcs + 4 * ordinal)
        if export_rva <= target < export_rva + extent:
            raise ValueError("Unexpected forwarded renderer function.")
        locate(target, 1, 0x60000000)
        start = locate(u32(data, names + 4 * i), 1)
        name = data[start:data.index(b"\0", start, table + extent)]
        if name <= previous:
            raise ValueError("Expected sorted, unique DLL exports.")
        previous = name
        exports.add(name.decode("ascii"))
    return exports


def verify_library(data):
    """Require named, callable exports for every display adapter."""
    try:
        if set(API).issubset(_renderer_exports(data)):
            return
    except (ValueError, struct.error):
        pass
    raise ValueError(f"{LIBRARY} is not the expected 32-bit display library.")


@dataclass(frozen=True)
class Payload:
    dll: bytes
    hooks: dict

    @classmethod
    def load(cls, folder):
        if isinstance(folder, str):
            folder = Path(folder)
        try:
            expected = json.loads((folder / MANIFEST).read_text(encoding="ascii"))
            dll = (folder / LIBRARY).read_bytes()
            obj = (folder / HOOKS).read_bytes()
        except FileNotFoundError as e:
            raise ValueError(f"Missing {Path(e.filename).name}. Extract the full Clash4K "
                             "bundle or build it with tools/build.py.") from e
        if expected != manifest(dll, obj):
            raise ValueError("Renderer files do not match this build. Extract a complete bundle.")
        verify_library(dll)
        return cls(dll, json.loads(obj))
