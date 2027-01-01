"""Build the freestanding x86 DLL with GNU g++ and binutils on Linux."""

import hashlib
import json
import sys
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build"
DLL = OUT / "Clash4K.dll"


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def inspect(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True)


def renderer():
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as work:
        obj = Path(work) / "renderer.o"
        coff = obj.with_suffix(".obj")
        # No runtime, headers or 32-bit system libraries are needed. Match
        # Watcom's four-byte stack alignment at the cdecl boundary.
        run("g++", "-std=c++17", "-m32", "-Os", "-ffreestanding", "-fno-stack-protector",
            "-fno-pic", "-fno-pie", "-fno-asynchronous-unwind-tables", "-fno-exceptions",
            "-fno-rtti", "-fno-unwind-tables", "-fleading-underscore", "-fno-ident",
            "-mno-sse", "-mpreferred-stack-boundary=2", "-mincoming-stack-boundary=2",
            "-Wall", "-Wextra", "-Werror", "-c", "src/renderer.cpp", "-o", obj)
        # COFF has different relocation semantics. Require standalone text
        # containing only internal relative calls before converting it.
        if inspect("nm", "-u", obj).strip() or "R_386_" in inspect("objdump", "-r", obj):
            raise ValueError("Renderer must have no external code or data references.")
        run("objcopy", "-O", "pe-i386", "-j", ".text", obj, coff)
        target = Path(work) / DLL.name
        run("ld", "-mi386pe", "--dll", "-s", "--no-insert-timestamp", "--entry", "0",
            "--dynamicbase", "--nxcompat", "--image-base", "0x6C340000",
            "--disable-auto-import", "-o", target, coff, "src/renderer.def")
        target.replace(DLL)
    print(hashlib.sha256(DLL.read_bytes()).hexdigest(), DLL.name)


if __name__ == "__main__":
    from assemble import assemble
    sys.path.insert(0, str(ROOT))
    from c4k.payload import HOOKS, MANIFEST, manifest

    run("g++", "-std=c++17", "-m32", "-ffreestanding", "-Wall", "-Wextra", "-Werror",
        "-fsyntax-only", "tests/geometry.cpp")
    renderer()
    assemble(ROOT, OUT / HOOKS)
    files = manifest(DLL.read_bytes(), (OUT / HOOKS).read_bytes())
    (OUT / MANIFEST).write_text(json.dumps(files, indent=2) + "\n", encoding="ascii")
