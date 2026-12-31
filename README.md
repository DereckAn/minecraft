# Mods for my friends

- [Stardew Valley](#stardew-valley)
  - [Publish the mod pack](#for-the-host-publish-the-stardew-mod-pack)
- [Minecraft](#minecraft)

# Stardew Valley

The installer finds Stardew Valley, checks that SMAPI is installed, and adds missing mods from my pack. It keeps your existing mods and flags version differences.

**1.** Install the game with Steam, and then [SMAPI](https://smapi.io).

**2.** Copy the line for your computer, paste it in the terminal and press Enter:

<h3>Windows (app: PowerShell)</h3>

```powershell
irm https://raw.githubusercontent.com/DereckAn/minecraft/main/stardew/get.ps1 | iex
```

<h3>Mac and Linux (app: Terminal)</h3>

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/DereckAn/minecraft/main/stardew/get.sh)"
```

**3.** When prompted, paste the mod pack link I sent you and press Enter. The installer uses a valid `StardewMods` ZIP from Downloads if it finds one. If the link fails in the terminal, open it in your browser, save `StardewMods.zip` to Downloads, and run the same command again.

**4.** Review the installer summary, then launch Stardew Valley through SMAPI.

When I share a new pack, move any old `StardewMods*.zip` files and the extracted `stardew` folder out of Downloads before running the same command with the new link. Mods flagged as a different version need to be updated by hand.

## For the host: publish the Stardew mod pack

Install Python 3 and [GitHub CLI](https://cli.github.com/), then run `gh auth login` once with an account that can create releases in `DereckAn/minecraft`. Releases in this repo are public, so use these commands only for a pack you have permission to redistribute. [Private sharing instructions](stardew/README.md#for-the-host)

Run the command for your system from the root of this repo. Use a new tag for each release, such as `stardew-mods-v2` for the second pack. If you installed Stardew Valley in a different Steam library, pass its `Mods` folder to `pack.py`.

### macOS

```bash
python3 stardew/pack.py && gh release create stardew-mods-v1 stardew/StardewMods.zip --repo DereckAn/minecraft --title "Stardew Valley Mod Pack" --notes "Download StardewMods.zip for the Stardew Valley installer."
```

### Linux

```bash
python3 stardew/pack.py "$HOME/.local/share/Steam/steamapps/common/Stardew Valley/Mods" && gh release create stardew-mods-v1 stardew/StardewMods.zip --repo DereckAn/minecraft --title "Stardew Valley Mod Pack" --notes "Download StardewMods.zip for the Stardew Valley installer."
```

### Windows PowerShell

```powershell
py -3 stardew/pack.py "C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley\Mods"; if ($?) { gh release create stardew-mods-v1 stardew/StardewMods.zip --repo DereckAn/minecraft --title "Stardew Valley Mod Pack" --notes "Download StardewMods.zip for the Stardew Valley installer." }
```

Open the release URL printed by `gh`, copy the link for `StardewMods.zip` under **Assets**, and send that link to your friends.

<br/>

# Minecraft


To install Java, git, fabric, and some mods please run this command

> [!IMPORTANT]
> Just copy and paste the line of code you need in your terminal

<!-- ## MacOs and Linux -->
<h2 style="color: green;">MacOs and Linux</h2>

```
sudo sh -c "$(curl -fsSL https://raw.githubusercontent.com/DereckAn/minecraft/main/scripts/install_farbic_mods_mac&linux.sh)"
```

<!-- ## Windows (PowerShell) -->
<h2 style="color: green;">Windows (PowerShell)</h2>

```
iex ((New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/DereckAn/minecraft/main/scripts/install_fabric_mods_windows.ps1'))
```
<br/>
<br/>
<br/>
<br/>
<br/>
<br/>

> [!WARNING]
> Just for the server. (Linux)
```
sh -c "$(curl -fsSL https://raw.githubusercontent.com/DereckAn/minecraft/main/server/installmods.sh)"
```
