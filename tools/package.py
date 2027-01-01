"""Package the optional two-file launcher without game data or local diagnostics."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from c4k.package import archive, launcher_files
from c4k.payload import digest


def main():
    outputs = launcher_files()
    for name in ("README.md", "LICENSE"):
        outputs[name] = (ROOT / name).read_bytes()
    data = archive(outputs)
    name = ROOT / "build" / "Clash4K-Windows.zip"
    name.write_bytes(data)
    if name.read_bytes() != data:
        raise OSError("Could not verify the Windows package.")
    print(digest(data), name.name)


if __name__ == "__main__":
    main()
