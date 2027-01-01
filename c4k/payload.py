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


def verify_library(data):
    """Check that the bundle targets the Win32 renderer API before writing."""
    if len(data) >= 512 and data[:2] == b"MZ":
        pe = u32(data, 0x3C)
        if (pe <= len(data) - 0x100 and data[pe:pe + 6] == b"PE\0\0\x4c\x01"
                and struct.unpack_from("<H", data, pe + 22)[0] & 0x2000
                and data[pe + 24:pe + 26] == b"\x0b\x01"
                and all(name.encode("ascii") + b"\0" in data for name in API)):
            return
    raise ValueError(f"{LIBRARY} is not the expected 32-bit display library.")


@dataclass(frozen=True)
class Payload:
    dll: bytes
    hooks: dict

    @classmethod
    def load(cls, folder):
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
