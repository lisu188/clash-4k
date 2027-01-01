"""Produce a portable, resolution-independent object from our GNU as sources.

Resolve all internal references here. Only host-relative calls, dimensions,
Windows import slots and loader-adjusted pointers remain for installation.
No game binary is needed to assemble the adapters.
"""

from collections import defaultdict
import json
from pathlib import Path
import struct
import subprocess
import tempfile


def assemble(root, output, runtime=None):
    source = Path(root) / "src" / "x86"
    output = Path(output).resolve()
    output.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as folder:
        obj = Path(folder) / "hooks.o"
        binary = obj.with_suffix(".bin")

        def command(*args):
            return subprocess.check_output(args, cwd=source, text=True)

        command("as", "--32", "--fatal-warnings", "hooks.s", "-o", obj)
        command("objcopy", "-O", "binary", "-j", ".text", obj, binary)
        code = bytearray(binary.read_bytes())
        symbols = {}
        for line in command("nm", "-g", "--defined-only", obj).splitlines():
            value, kind, name = line.split()
            if kind != "T" or name in symbols:
                raise ValueError(f"Unexpected export {line}")
            symbols[name] = int(value, 16)

        fields = defaultdict(list)
        for line in command("objdump", "-r", "-j", ".text", obj).splitlines():
            if "R_386_" not in line:
                continue
            offset, kind, name = line.split()
            pos = int(offset, 16)
            if kind == "R_386_16":
                if name not in ("width", "height"):
                    raise ValueError(f"Invalid short field {name}")
                fields[name + "16"].append(pos)
                continue
            value = struct.unpack_from("<I", code, pos)[0]
            if kind == "R_386_PC32":
                value -= pos
                if name == "*ABS*":
                    fields["relative"].append(pos)
                else:
                    value += symbols[name]
            elif kind == "R_386_32":
                if name in symbols:
                    value += symbols[name]
                    name = ".text"
                fields[name].append(pos)
            else:
                raise ValueError(f"Unsupported relocation {line}")
            struct.pack_into("<I", code, pos, value & 0xFFFFFFFF)
    result = {"text": code.hex(), "symbols": symbols, "fields": fields}
    if runtime is not None:
        result["runtime"] = runtime
    output.write_text(json.dumps(result, separators=(",", ":"), sort_keys=True) + "\n",
                      encoding="ascii")
    print(f"{len(code)} bytes, {len(symbols)} entries, {sum(map(len, fields.values()))} fixups")


if __name__ == "__main__":
    base = Path(__file__).resolve().parents[1]
    assemble(base, base / "build" / "hooks.json")
