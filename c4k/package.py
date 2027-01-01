"""Build the portable Windows launcher from an explicit list of mod files."""

from importlib.resources import files
from io import BytesIO
from zipfile import ZipFile, ZipInfo

from .imports import LIBRARY
from .payload import HOOKS, MANIFEST, Payload

ROOT = files("c4k").parent
BUNDLE = ROOT / "build"
COMMAND = "Clash4K.cmd"
APP = "Clash4K.pyzw"
MODULES = ("__init__", "__main__", "imports", "install", "launcher", "layout",
           "link", "package", "patch", "payload", "pe")
ENTRY = b"""import sys
if len(sys.argv) > 1:
    from c4k.__main__ import main
else:
    from c4k.launcher import main
raise SystemExit(main())
"""


def archive(contents):
    """Use byte-stable zip entries across Windows and Linux source builds."""
    data = BytesIO()
    with ZipFile(data, "w") as app:
        for name, payload in sorted(contents.items()):
            entry = ZipInfo(name)
            entry.create_system = 0
            entry.external_attr = 0x20
            app.writestr(entry, payload)
    return data.getvalue()


def launcher_files(bundle=BUNDLE):
    # Vend only the verified renderer, the CLI and the graphical launcher.
    Payload.load(bundle)
    command = (ROOT / COMMAND).read_bytes().replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
    entries = {"__main__.py": ENTRY, "LICENSE": (ROOT / "LICENSE").read_bytes(),
               COMMAND: command}
    for module in MODULES:
        path = f"c4k/{module}.py"
        entries[path] = (ROOT / path).read_bytes().replace(b"\r\n", b"\n")
    for item in (LIBRARY, HOOKS, MANIFEST):
        entries["build/" + item] = (bundle / item).read_bytes()
    return {COMMAND: command, APP: archive(entries)}
