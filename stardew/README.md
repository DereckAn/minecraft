# Stardew Valley mods

Installs the same mods as the host. It finds the game, checks SMAPI, and only installs the mods that are missing.
It never changes or deletes a mod you already have.

## Install the mods

The easy way is the line in the [main readme](https://github.com/DereckAn/minecraft#stardew-valley). It gets the mods,
unzips them and installs them.

By hand: install [SMAPI](https://smapi.io), unzip `StardewMods.zip` in Downloads, and run the line for your computer.

**Mac or Linux:**

```bash
bash ~/Downloads/stardew/install.sh
```

**Windows:**

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\Downloads\stardew\install.ps1"
```

If Windows makes a folder with the name of the zip, the path is `Downloads\StardewMods\stardew\install.ps1`.

At the end it says what it installed. Lines with `!` need a look by hand: a mod with another version, one that's
incomplete, or a folder that's in the way.

## For the host

After you change your mods, make the zip again:

```bash
python3 ~/Documents/GIT/minecraft/stardew/pack.py && open -R ~/Documents/GIT/minecraft/stardew/StardewMods.zip
```

Then upload it to a private place, like Google Drive or Dropbox, share it with "anyone with the link", and send the link to your friends.
Don't put the link in this repo. The mods belong to their authors and the repo is public, so git also ignores `mods/`
and the zip.

To test the scripts on this computer, run `python3 test.py`. GitHub also runs it on Windows, Linux and Mac after each change.
It uses a fake game and fake mods.
