# Installs the Stardew Valley mods that are missing on this Windows computer. It never changes or deletes a mod that's already there.
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1 ["path of the game folder"]
param([string]$GamePath)
$ErrorActionPreference = 'Stop'
$pack = Join-Path $PSScriptRoot 'mods'
$list = Join-Path $pack 'list.txt'
if (-not (Test-Path -LiteralPath $list)) { Write-Host 'Can''t find the mods. The folder "mods" must be next to this script.'; exit 1 }

# 1. the game
function Get-RegistryValue($key, $name) { (Get-ItemProperty -Path $key -Name $name -ErrorAction SilentlyContinue).$name }
function Get-GameFolders {
    Get-RegistryValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 413150' 'InstallLocation'
    $steam = @((Get-RegistryValue 'HKCU:\Software\Valve\Steam' 'SteamPath'), (Get-RegistryValue 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' 'InstallPath'), 'C:\Program Files (x86)\Steam') | Where-Object { $_ }
    foreach ($folder in $steam) {
        "$folder\steamapps\common\Stardew Valley"
        $libraries = "$folder\steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $libraries) {
            Get-Content -LiteralPath $libraries | ForEach-Object { if ($_ -match '^\s*"path"\s+"(.*)"\s*$') { $Matches[1].Replace('\\', '\') + '\steamapps\common\Stardew Valley' } }
        }
    }
    Get-RegistryValue 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games\1453375253' 'path'
}
$folders = if ($GamePath) { @($GamePath) } else { @(Get-GameFolders) }
$game = $folders | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ 'Stardew Valley.dll')) } | Select-Object -First 1
if (-not $game) {
    Write-Host "Can't find Stardew Valley."
    Write-Host "Install it first. If it's already installed, run this again with its folder at the end:"
    Write-Host '  powershell -ExecutionPolicy Bypass -File install.ps1 "D:\Games\Stardew Valley"'
    exit 1
}
Write-Host "Game:  $game"

# 2. SMAPI
if (-not (Test-Path -LiteralPath (Join-Path $game 'StardewModdingAPI.dll'))) {
    Write-Host 'SMAPI: not installed. The mods need it.'
    Write-Host 'Get it at https://smapi.io, install it, and run this again.'
    exit 1
}
Write-Host 'SMAPI: installed'

# 3. the Mods folder
$mods = Join-Path $game 'Mods'
[void][IO.Directory]::CreateDirectory($mods)

# 4. what's installed: the ID and version of each mod. A manifest also has the IDs of other mods, but deeper inside.
function Read-Manifest($path) {
    $depth = 0; $last = ''; $id = ''; $version = ''
    foreach ($part in [regex]::Matches([IO.File]::ReadAllText($path), '"((?:\\.|[^"\\])*)"|//[^\n]*|/\*[\s\S]*?\*/|[{}\[\]]')) {
        $text = $part.Value
        if ($text -eq '{' -or $text -eq '[') { $depth++ }
        elseif ($text -eq '}' -or $text -eq ']') { $depth-- }
        elseif ($text[0] -eq '"' -and $depth -eq 1) {
            $word = $part.Groups[1].Value
            if ($last -eq 'UniqueID') { $id = $word }
            if ($last -eq 'Version') { $version = $word }
            $last = $word
        }
    }
    if ($id) { [pscustomobject]@{ Id = $id; Version = $version } }
}
$have = @{}
foreach ($file in [IO.Directory]::GetFiles($mods, 'manifest.json', 'AllDirectories')) {
    if ($file.Substring($mods.Length) -match '[\\/]\.') { continue } # folders that start with a dot are turned off
    $mod = Read-Manifest $file
    if ($mod) { $have[$mod.Id.ToLowerInvariant()] = $mod.Version }
}

# 5. install what's missing
Add-Type -AssemblyName System.IO.Compression.FileSystem
$installed = 0; $added = 0; $problems = 0
$rows = [IO.File]::ReadAllLines($list) | Where-Object { $_ } | ForEach-Object { $c = $_.Split("`t"); [pscustomobject]@{ Zip = $c[0]; Folder = $c[1]; Id = $c[2].ToLowerInvariant(); Version = $c[3]; Title = $c[4] } }
foreach ($group in ($rows | Group-Object Zip)) {
    $folder = $group.Group[0].Folder
    $target = Join-Path $mods $folder
    $missing = @($group.Group | Where-Object { -not $have.ContainsKey($_.Id) })
    $different = @($group.Group | Where-Object { $have.ContainsKey($_.Id) -and $have[$_.Id] -ne $_.Version })
    if ($missing.Count -eq 0) {
        $installed++
        if ($different.Count) {
            Write-Host "  ! different version: $(($different | ForEach-Object { "$($_.Title) (you have $($have[$_.Id]), the pack has $($_.Version))" }) -join ', ')"
            $problems++
        }
    }
    elseif ($missing.Count -lt $group.Group.Count) {
        Write-Host "  ! ${folder}: only part of it is installed. Missing: $(($missing | ForEach-Object { $_.Title }) -join ', ')"
        $problems++
    }
    elseif (Test-Path -LiteralPath $target) {
        Write-Host "  ! ${folder}: there's already a folder with this name, but the mod isn't in it. Look at it, then remove it and run this again."
        $problems++
    }
    else {
        $new = Join-Path $game "new-mod-$([guid]::NewGuid().ToString('N'))" # on the same disk, so moving it is instant
        try {
            [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $pack $group.Name), $new)
            [IO.Directory]::Move((Join-Path $new $folder), $target) # only when it's complete
        }
        finally { if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force } }
        Write-Host "  + $folder"
        $added++
    }
}
Write-Host ''
Write-Host "Done: $added installed now, $installed already there, $problems to check by hand."
