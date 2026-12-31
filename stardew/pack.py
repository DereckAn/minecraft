#!/usr/bin/env python3
"""Puts the mods from this computer in mods/, one zip each, and everything a friend needs in StardewMods.zip.

Run it again after changing your mods.

Usage: python3 pack.py ["path of the Mods folder"]
"""
import json, re, shutil, sys, zipfile
from pathlib import Path

here = Path(__file__).resolve().parent
source = Path(sys.argv[1] if len(sys.argv) > 1 else "~/Library/Application Support/Steam/steamapps/common/Stardew Valley/Contents/MacOS/Mods").expanduser()
out = here / "mods"
SKIP = {"ConsoleCommands", "SaveBackup"}  # SMAPI installs these itself


def private(path):
    """Files about your own farms, which friends don't need."""
    return path.name == ".DS_Store" or path.name.endswith("_SaveData.save")


def manifest(path):
    text = path.read_text(encoding="utf-8-sig")
    text = re.sub(r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/', lambda m: m[1] or "", text, flags=re.S)  # comments
    text = re.sub(r",(\s*[}\]])", r"\1", text)  # commas at the end of a list
    data = {key.lower(): value for key, value in json.loads(text).items()}
    return data["uniqueid"], data["version"], data["name"]


if not source.is_dir():
    sys.exit(f"Can't find the Mods folder: {source}")
shutil.rmtree(out, ignore_errors=True)
out.mkdir()
lines = []
for folder in sorted(p for p in source.iterdir() if p.is_dir() and p.name not in SKIP and not p.name.startswith(".")):
    mods = [manifest(p) for p in sorted(p for p in folder.rglob("*") if p.name.lower() == "manifest.json")]
    if not mods:
        print(f"skipped {folder.name}: it has no mods")
        continue
    name = re.sub(r"[^a-z0-9]+", "-", folder.name.lower()).strip("-") + ".zip"  # simple names, for any computer
    with zipfile.ZipFile(out / name, "w", zipfile.ZIP_DEFLATED) as pack:
        for path in sorted(folder.rglob("*")):
            if path.is_file() and not private(path):
                pack.write(path, path.relative_to(source))
    lines += ["\t".join((name, folder.name, *mod)) for mod in mods]
(out / "list.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")

# everything a friend needs in one file
with zipfile.ZipFile(here / "StardewMods.zip", "w", zipfile.ZIP_STORED) as pack:
    for path in [here / "README.md", here / "install.sh", here / "install.ps1", *sorted(out.iterdir())]:
        pack.write(path, Path("stardew") / path.relative_to(here))
print(f"{len({line.split(chr(9))[0] for line in lines})} zips with {len(lines)} mods, {sum(p.stat().st_size for p in out.iterdir()) / 1e6:.0f} MB, ready to share: {here / 'StardewMods.zip'}")
