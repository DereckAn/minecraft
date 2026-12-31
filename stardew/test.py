#!/usr/bin/env python3
"""Tests pack.py and the install script for this system, with a fake game and small fake mods in a temporary folder.

Usage: python3 test.py [shell]     (on Windows, shell is powershell or pwsh)
"""
import os, re, shutil, subprocess, sys, tempfile, threading, zipfile
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
WINDOWS, MAC = os.name == "nt", sys.platform == "darwin"
SHELL = sys.argv[1] if len(sys.argv) > 1 else "powershell" if WINDOWS else "bash"
TMP = Path(tempfile.mkdtemp(prefix="stardew test ")).resolve()  # with a space, like the real folders
failed = 0


def check(name, actual, expected):
    global failed
    if actual == expected:
        print(f"PASS {name}")
    else:
        failed += 1
        print(f"FAIL {name}\n  expected: {expected!r}\n  actual:   {actual!r}")


def write(path, text, encoding="utf-8"):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding=encoding)


def mod(folder, uid, version="1.0.0", file="manifest.json"):
    write(folder / file, f'{{ "Name": "{uid} name", "Version": "{version}", "UniqueID": "{uid}", "Dependencies": [ {{ "UniqueID": "Test.Simple" }} ] }}')
    write(folder / "assets" / "deep" / "file.txt", uid)


def files(folder):
    return {p.relative_to(folder).as_posix(): p.read_bytes() for p in sorted(folder.rglob("*")) if p.is_file()}


def fake_game(folder, smapi=True):
    """A folder with the files the script looks for. Returns where the Mods folder goes."""
    if MAC:
        folder = folder / "Contents" / "MacOS"
    write(folder / "Stardew Valley.dll", "")
    if smapi:
        write(folder / "StardewModdingAPI.dll", "")
    return folder / "Mods"


# a computer of a friend, with Steam in its normal place
class Computer:
    def __init__(self, name):
        self.home = TMP / name
        self.steam = self.home / ("Library/Application Support/Steam" if MAC else "Steam" if WINDOWS else ".local/share/Steam")
        (self.steam / "steamapps").mkdir(parents=True)
        self.game = self.steam / "steamapps" / "common" / "Stardew Valley"

    def use_steam(self):
        """The Windows script asks Windows where Steam is."""
        if WINDOWS:
            import winreg
            with winreg.CreateKey(winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam") as key:
                winreg.SetValueEx(key, "SteamPath", 0, winreg.REG_SZ, self.steam.as_posix().lower())  # how Steam writes it

    def install(self, *args, script=None):
        script = script or TMP / "stardew" / ("install.ps1" if WINDOWS else "install.sh")
        if WINDOWS:
            command = [SHELL, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(script), *map(str, args)]
            self.use_steam()
        else:
            command = [SHELL, str(script), *map(str, args)]
        run = subprocess.run(command, env={**os.environ, "HOME": str(self.home)}, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        self.output = run.stdout.decode("utf-8", "replace").replace("\r\n", "\n").strip()
        self.code = run.returncode
        return self.output.split("\n")[-1]


CI = os.environ.get("CI") == "true"
if WINDOWS and not CI:
    sys.exit("On Windows this only runs on GitHub, because it changes where Windows thinks Steam is.")

# the host's mods, with the odd things real ones have
host = TMP / "host Mods"
mod(host / "Simple", "Test.Simple")
mod(host / "[CP] Bob's Mod & More", "Test.Brackets", "2.1.0")
mod(host / "Big Mod" / "[CP] Big Mod", "Test.BigCP")
mod(host / "Big Mod" / "[FTM] Big Mod", "Test.BigFTM", file="Manifest.json")
write(host / "Odd" / "manifest.json", '{ // "UniqueID": "Wrong.One", {\n /* "UniqueID": "Wrong.Two" } */\n "ContentPackFor": { "UniqueID": "Test.Simple" },\n "Name": "Odd \\"mod\\"", "Description": "see https://example.com {", "uniqueid": "test.ODD",\n "Version": "1.2.3-beta", }', "utf-8-sig")
mod(host / "SaveBackup", "SMAPI.SaveBackup")
write(host / "Simple" / "data" / "Farm_123_SaveData.save", "private")
write(host / "Simple" / ".DS_Store", "")
write(host / "Not a mod" / "readme.txt", "")

# pack it, in a copy of this folder
for name in ("pack.py", "install.sh", "install.ps1", "README.md"):
    (TMP / "source").mkdir(exist_ok=True)
    shutil.copy(HERE / name, TMP / "source")
subprocess.run([sys.executable, str(TMP / "source" / "pack.py"), str(host)], check=True)
with zipfile.ZipFile(TMP / "source" / "StardewMods.zip") as pack:
    pack.extractall(TMP)  # like a friend does
expected = {k: v for k, v in files(host).items() if not re.search(r"SaveBackup|SaveData|DS_Store|Not a mod", k)}

pc = Computer("empty")
mods = fake_game(pc.game)
check("no mods: installs them all", pc.install(), "Done: 4 installed now, 0 already there, 0 to check by hand.")
check("no mods: exactly the host's files, without private ones", files(mods), expected)
check("again: nothing to do", pc.install(), "Done: 0 installed now, 4 already there, 0 to check by hand.")
check("again: nothing changed", files(mods), expected)

pc = Computer("mixed")
mods = fake_game(pc.game)
mod(mods / "My own mod", "Friend.Own")
mod(mods / "renamed", "TEST.simple")  # the same mod in another folder
mod(mods / "[CP] Bob's Mod & More", "Test.Brackets", "1.9.0")
mod(mods / "Big Mod" / "[CP] Big Mod", "Test.BigCP")
write(mods / "Odd" / "notes.txt", "mine")
before = files(mods)
check("mixed: summary", pc.install(), "Done: 0 installed now, 2 already there, 3 to check by hand.")
check("mixed: other version", "Test.Brackets name (you have 1.9.0, the pack has 2.1.0)" in pc.output, True)
check("mixed: incomplete", "Big Mod: only part of it is installed. Missing: Test.BigFTM name" in pc.output, True)
check("mixed: folder in the way", "Odd: there's already a folder with this name" in pc.output, True)
check("mixed: the friend's files didn't change", files(mods), before)
shutil.rmtree(mods / "Odd")
check("one missing: only that one", pc.install(), "Done: 1 installed now, 2 already there, 2 to check by hand.")
check("one missing: the rest didn't change", {k: v for k, v in files(mods).items() if not k.startswith("Odd/")}, {k: v for k, v in before.items() if not k.startswith("Odd/")})

pc = Computer("turned off")
mods = fake_game(pc.game)
mod(mods / ".Simple", "Test.Simple")  # SMAPI ignores folders that start with a dot
check("a mod that's turned off doesn't count", pc.install(), "Done: 4 installed now, 0 already there, 0 to check by hand.")

pc = Computer("other drive")
library = TMP / "Big Drive" / "Steam Library"
mods = fake_game(library / "steamapps" / "common" / "Stardew Valley")
escaped = [str(p).replace("\\", "\\\\") for p in (pc.steam, library)]
write(pc.steam / "steamapps" / "libraryfolders.vdf", '"libraryfolders"\n{\n' + "".join(f'\t"{i}"\n\t{{\n\t\t"path"\t\t"{p}"\n\t\t"label"\t\t""\n\t}}\n' for i, p in enumerate(escaped)) + "}\n")
check("game on another drive", pc.install(), "Done: 4 installed now, 0 already there, 0 to check by hand.")
check("game on another drive: files", files(mods), expected)

pc = Computer("no smapi")
mods = fake_game(pc.game, smapi=False)
check("no SMAPI: explains it", pc.install(), "Get it at https://smapi.io, install it, and run this again.")
check("no SMAPI: stops and changes nothing", (pc.code, mods.exists()), (1, False))

pc = Computer("no game")
pc.install()
check("no game: explains it and stops", (pc.code, pc.output.split("\n")[0]), (1, "Can't find Stardew Valley."))
given = TMP / "given" / "Stardew Valley"
mods = fake_game(given)
check("game in a folder you choose", pc.install(given), "Done: 4 installed now, 0 already there, 0 to check by hand.")

# the one-line command: finds the zip in Downloads, or downloads it
def get(pc, link="", answer=""):
    """Run it like a friend does, from the text of the script."""
    script = HERE / ("get.ps1" if WINDOWS else "get.sh")
    if WINDOWS:
        command = [SHELL, "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", f"iex (Get-Content -Raw '{script}')"]
    else:
        command = [SHELL, "-c", script.read_text(encoding="utf-8")]
    env = {**os.environ, "HOME": str(pc.home), "STARDEW_DOWNLOADS": str(pc.home / "Downloads"), "STARDEW_LINK": link}
    run = subprocess.run(command, env=env, input=(answer + "\n").encode(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
    pc.output = run.stdout.decode("utf-8", "replace").replace("\r\n", "\n").strip()
    return pc.output.split("\n")[-1]


class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Quiet, directory=TMP / "source"))
threading.Thread(target=server.serve_forever, daemon=True).start()
site = f"http://127.0.0.1:{server.server_port}"
ALL = "Done: 4 installed now, 0 already there, 0 to check by hand."

pc = Computer("command")
mods = fake_game(pc.game)
pc.use_steam()
downloads = pc.home / "Downloads"
write(downloads / "StardewMods (1).zip", "not a zip")
shutil.copy(TMP / "source" / "StardewMods.zip", downloads / "StardewMods.zip")
os.utime(downloads / "StardewMods.zip", (1, 1))  # older than the broken one
check("command: uses the zip in Downloads", get(pc), ALL)
check("command: same files", files(mods), expected)
check("command: again", get(pc), "Done: 0 installed now, 4 already there, 0 to check by hand.")

for name, args in {"asks for the link": {"answer": f"{site}/StardewMods.zip"}, "takes the link": {"link": f"{site}/StardewMods.zip"}}.items():
    shutil.rmtree(mods)
    shutil.rmtree(downloads, ignore_errors=True)
    downloads.mkdir()
    check(f"command: {name}", get(pc, **args), ALL)
    check(f"command: {name}, same files", files(mods), expected)
get(pc, link=f"{site}/README.md")
check("command: a link to something else", "That link didn't give the mods file." in pc.output, True)
get(pc)
check("command: no link", "No link. Ask the host for it" in pc.output, True)
if not WINDOWS:
    shutil.rmtree(mods)
    shutil.copytree(TMP / "stardew", downloads / "stardew")
    check("command: Safari already unzipped it", get(pc), ALL)

alone = TMP / "alone"
alone.mkdir()
script = Path(shutil.copy(TMP / "stardew" / ("install.ps1" if WINDOWS else "install.sh"), alone))
check("script without its mods folder: stops", (pc.install(script=script)[:20], pc.code), ("Can't find the mods.", 1))

shutil.rmtree(TMP, ignore_errors=True)
print(f"\n{SHELL} on {sys.platform}: {'all passed' if not failed else f'{failed} failed'}")
sys.exit(bool(failed))
