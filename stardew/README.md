# Stardew Valley mods

Installs the same mods as the host. It finds the game, checks SMAPI, and only installs the mods that are missing.
It never changes or deletes a mod you already have.

## Install the mods

1. Install [SMAPI](https://smapi.io), if you don't have it.
2. Unzip `StardewMods.zip` in your Downloads folder.
3. Copy the line for your computer, paste it in the terminal and press Enter.

**Mac or Linux** (open the app **Terminal**):

```bash
bash ~/Downloads/stardew/install.sh
```

**Windows** (open the app **PowerShell**):

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\Downloads\stardew\install.ps1"
```

If Windows makes a folder with the name of the zip, the path is `Downloads\StardewMods\stardew\install.ps1`.

At the end it says what it installed. Lines with `!` need a look by hand: a mod with another version, one that's
incomplete, or a folder that's in the way.

## For the host

After you change your mods, make a new `StardewMods.zip` and send it to your friends:

```bash
python3 pack.py
```

The mods belong to their authors, so git ignores `mods/` and the zip. Share them only with your friends, not in a public place.

To test the scripts on this computer, run `python3 test.py`. GitHub also runs it on Windows, Linux and Mac after each change.
It uses a fake game and fake mods.
