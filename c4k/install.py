"""Install complete, independent copies beside the user's original game."""

import json
import os
from pathlib import Path
import stat
import tempfile

from .imports import LIBRARY
from .package import BUNDLE, launcher_files
from .patch import build
from .payload import Payload, digest
from .pe import EXE_SHA256, verify_game

RECEIPT = "Clash4K-build.json"
PRIVATE_DIRS = ("sv4k", "GFX/c4gfx", "c4gfx")


def regular(path, directory=False):
    """Distinguish a missing path from an existing link, junction or wrong type."""
    try:
        info = path.lstat()
    except FileNotFoundError:
        return False
    wanted = stat.S_ISDIR if directory else stat.S_ISREG
    if not wanted(info.st_mode) or getattr(info, "st_file_attributes", 0) & 0x400:
        raise ValueError(f"Expected a plain {'folder' if directory else 'file'} at {path}")
    return True


def fingerprint(path):
    if not regular(path):
        return None
    return digest(path.read_bytes())


def original(game):
    path = game / "clash95.exe"
    if not regular(path):
        raise ValueError(f"Select the GOG folder containing clash95.exe. Checked {game}")
    data = path.read_bytes()
    verify_game(data)
    return data


def owned_files(game):
    path = game / RECEIPT
    if not regular(path):
        return {}
    saved = json.loads(path.read_text(encoding="ascii"))
    if (not isinstance(saved, dict) or saved.get("original") != EXE_SHA256
            or not isinstance(saved.get("files"), dict)):
        raise ValueError(f"Unexpected build record at {path}")
    return saved["files"]


def initial_files(game, import_saves):
    """Seed preferences once. Import a numbered save only into an empty slot."""
    seeds = {}
    for src, dst in (("options.cfg", "clash4k.cfg"), ("default.rec", "clash4k.rec")):
        if not regular(game / dst) and regular(game / src):
            seeds[dst] = (game / src).read_bytes()
    if import_saves and regular(game / "save", True):
        for number in range(11):
            files = [f"{number}.dat", f"{number}.fac"]
            if not regular(game / "save" / files[0]):
                continue
            if any(regular(game / "sv4k" / name) for name in files):
                continue
            for name in files:
                source = game / "save" / name
                if regular(source):
                    seeds[f"sv4k/{name}"] = source.read_bytes()
    return seeds


def publish(game, changes, directories):
    """Stage complete files on the destination volume. Undo this run on error."""
    if not (changes or directories):
        return
    work = Path(tempfile.mkdtemp(prefix=".clash4k-", dir=game))
    staged, backups, created, made = [], [], [], []
    try:
        for i, (name, (before, data)) in enumerate(changes.items()):
            temp = work / str(i)
            staged.append(temp)
            temp.write_bytes(data)
        for directory in directories:
            directory.mkdir()
            made.append(directory)
        for temp, (name, (before, data)) in zip(staged, changes.items()):
            target = game / name
            if fingerprint(target) != before:
                raise ValueError(f"{target.name} changed while building. Please retry.")
            if before is None:
                # A concurrent installer or a new save must never get overwritten.
                with target.open("xb") as dst:
                    created.append(target)
                    dst.write(data)
            else:
                backup = work / (temp.name + ".old")
                os.replace(target, backup)
                backups.append((target, backup))
                os.replace(temp, target)
            if fingerprint(target) != digest(data):
                raise OSError(f"Write verification failed for {target.name}")
    except BaseException:
        for target, backup in reversed(backups):
            os.replace(backup, target)
        for target in reversed(created):
            target.unlink(missing_ok=True)
        for directory in reversed(made):
            if not any(directory.iterdir()):
                directory.rmdir()
        raise
    else:
        for _, backup in backups:
            backup.unlink()
    finally:
        for temp in staged:
            temp.unlink(missing_ok=True)
        if not any(work.iterdir()):
            work.rmdir()


def install(game, layouts, *, dry_run=False, verify=False, replace=False,
            import_saves=False, launcher=False, standalone=False, bundle=BUNDLE):
    """Validate the entire request before publishing any output."""
    game = Path(game).resolve()
    if not layouts or verify and (dry_run or replace or import_saves):
        raise ValueError("Choose resolutions and a single install or verification mode.")
    source = original(game)
    payload = Payload.load(bundle)
    products = {} if standalone else {LIBRARY: payload.dll}
    if launcher:
        products.update(launcher_files(bundle))
    for layout in dict.fromkeys(layouts):
        name = layout.executable(standalone)
        products[name] = build(source, layout, payload.hooks, standalone=standalone)

    previous = owned_files(game)
    record = dict(previous)
    messages, changes = [], {}
    for name, data in products.items():
        current = fingerprint(game / name)
        expected = digest(data)
        if current == expected:
            action = "Verified"
        elif verify:
            reason = "missing" if current is None else "different"
            raise ValueError(f"{name} is {reason}. Rebuild from the complete package.")
        elif current is None:
            action = "Would create" if dry_run else "Created"
            changes[name] = (None, data)
        elif previous.get(name) != current:
            raise ValueError(f"Preserving modified or unrecognized file {name}.")
        elif not replace:
            raise ValueError(f"An earlier build of {name} exists. Use --replace to update it.")
        else:
            action = "Would update" if dry_run else "Updated"
            changes[name] = (current, data)
        record[name] = expected
        messages.append(f"{action}  {name}  {expected}")

    directories = []
    for name in ("GFX", *PRIVATE_DIRS):
        path = game / name
        if not regular(path, True):
            if verify:
                raise ValueError(f"Missing game folder {name}. Rebuild to initialize it.")
            directories.append(path)
    if verify:
        return messages

    seeds = initial_files(game, import_saves)
    for name, data in seeds.items():
        changes[name] = (None, data)
    if seeds:
        messages.append(("Would initialize " if dry_run else "Initialized ") + ", ".join(seeds))
    if record != previous:
        contents = json.dumps({"original": EXE_SHA256, "files": record}, indent=2, sort_keys=True)
        changes[RECEIPT] = (fingerprint(game / RECEIPT), (contents + "\n").encode("ascii"))

    if not dry_run:
        publish(game, changes, directories)
    return messages
