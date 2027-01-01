"""Command-line builder for independent Windows display profiles."""

import argparse
from pathlib import Path
import sys

from .install import install
from .layout import DEFAULT, PRESETS, Layout


def find_game():
    here = Path(__file__).resolve().parents[1]
    for folder in (Path.cwd(), here, here.parent):
        if (folder / "clash95.exe").is_file():
            return folder
    return Path.cwd()


def main(argv=None):
    parser = argparse.ArgumentParser(prog="Clash4K", description=__doc__)
    parser.add_argument("--game", type=Path, help="GOG folder containing the original clash95.exe")
    parser.add_argument("-r", "--resolution", action="append", metavar="WIDTHxHEIGHT",
                        help=f"even dimensions, repeat for more copies (default {DEFAULT})")
    parser.add_argument("--list", action="store_true", help="print the preset sizes")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--dry-run", action="store_true", help="build and preflight without writing")
    mode.add_argument("--verify", action="store_true", help="compare installed copies and any required DLL")
    parser.add_argument("--replace", action="store_true", help="update intact managed copies")
    parser.add_argument("--import-saves", action="store_true", help="copy into empty Clash4K slots")
    parser.add_argument("--standalone", action="store_true",
                        help="build or verify a copy with the renderer built in")
    parser.add_argument("--launcher", action="store_true", help="include the two-file Windows launcher")
    opts = parser.parse_args(argv)
    if opts.list:
        print("\n".join(PRESETS))
        return 0
    try:
        sizes = [Layout.parse(size) for size in opts.resolution or [DEFAULT]]
        game = opts.game or find_game()
        messages = install(game, sizes, dry_run=opts.dry_run, verify=opts.verify,
                           replace=opts.replace, import_saves=opts.import_saves,
                           launcher=opts.launcher, standalone=opts.standalone)
    except (OSError, ValueError) as error:
        print(f"Clash4K could not finish. {error}", file=sys.stderr)
        return 1
    print(game.resolve(), *messages, sep="\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
