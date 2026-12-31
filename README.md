# Mods for my friends

- [Stardew Valley](#stardew-valley)
- [Minecraft](#minecraft)

# Stardew Valley

Installs the same mods as me. It only adds the ones you're missing, and never changes or deletes yours.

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

**3.** Paste the link I sent you and press Enter. If you already have `StardewMods.zip` in Downloads, it uses that one and
doesn't ask.

When I tell you there are new mods, run the same line again. If there's an old `StardewMods.zip` in Downloads, delete it first.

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