#!/bin/bash
# Installs the Stardew Valley mods that are missing on this Mac (or Linux computer). It never changes or deletes a mod that's already there.
# Usage: bash install.sh ["path of the game folder"]
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
list="$here/mods/list.txt"
[ -f "$list" ] || { echo "Can't find the mods. The folder \"mods\" must be next to this script."; exit 1; }

command -v unzip >/dev/null || { echo "This needs the program \"unzip\". Install it (for example: sudo apt install unzip) and run this again."; exit 1; }

# 1. the game
find_game() {
    local steam library
    for steam in "$HOME/Library/Application Support/Steam" "$HOME/.steam/steam" "$HOME/.local/share/Steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
        [ -d "$steam/steamapps" ] || continue
        { echo "$steam"; sed -nE 's/^[[:space:]]*"path"[[:space:]]+"(.*)"[[:space:]]*$/\1/p' "$steam/steamapps/libraryfolders.vdf" 2>/dev/null || true; } |
            while IFS= read -r library; do echo "$library/steamapps/common/Stardew Valley"; done
    done
    echo "/Applications/Stardew Valley.app"
    echo "$HOME/GOG Games/Stardew Valley/game"
}
is_game() { [ -f "$1/Stardew Valley.dll" ]; }
game=""
while IFS= read -r folder; do
    for path in "$folder/Contents/MacOS" "$folder"; do
        if [ -z "$game" ] && is_game "$path"; then game="$path"; fi
    done
done < <(if [ $# -gt 0 ]; then echo "$1"; else find_game; fi)
if [ -z "$game" ]; then
    echo "Can't find Stardew Valley."
    echo "Install it first. If it's already installed, run this again with its folder:"
    echo "  bash install.sh \"/path/to/Stardew Valley\""
    exit 1
fi
echo "Game:  $game"

# 2. SMAPI
if [ ! -f "$game/StardewModdingAPI.dll" ]; then
    echo "SMAPI:  not installed. The mods need it."
    echo "Get it at https://smapi.io, install it, and run this again."
    exit 1
fi
echo "SMAPI: installed"

# 3. the Mods folder
mods="$game/Mods"
mkdir -p "$mods"

# 4. what's installed: the ID and version of each mod. A manifest also has the IDs of other mods, but deeper inside.
read_manifest='
    { text = text $0 "\n" }
    END {
        for (i = 1; i <= length(text); i++) {
            c = substr(text, i, 1)
            if (quoted) {
                if (c == "\\") { word = word c substr(text, ++i, 1) }
                else if (c == "\"") {
                    quoted = 0
                    if (depth == 1) {
                        if (tolower(last) == "uniqueid") id = word
                        if (tolower(last) == "version") version = word
                        last = word
                    }
                }
                else word = word c
            }
            else if (c == "\"") { quoted = 1; word = "" }
            else if (substr(text, i, 2) == "//") { while (i < length(text) && substr(text, i, 1) != "\n") i++ }
            else if (substr(text, i, 2) == "/*") { i += 2; while (i < length(text) && substr(text, i, 2) != "*/") i++; i++ }
            else if (c == "{" || c == "[") depth++
            else if (c == "}" || c == "]") depth--
        }
        if (id != "") print tolower(id) "\t" version
    }'
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# folders that start with a dot are turned off. Look from inside Mods, because on Linux Steam itself is in one.
(cd "$mods" && find -L . -iname manifest.json -not -path '*/.*' -exec awk "$read_manifest" {} \;) >"$tmp/installed.txt"

# 5. install what's missing
tab="$(printf '\t')"
installed=0 added=0 problems=0
while IFS= read -r zip; do
    folder="" have=0 missing="" older=""
    while IFS="$tab" read -r _ name id version title; do
        folder="$name"
        found="$(awk -F "$tab" -v id="$id" '$1 == tolower(id) { print "v" $2; exit }' "$tmp/installed.txt")"
        if [ -z "$found" ]; then
            missing="$missing, $title"
        else
            have=$((have + 1))
            [ "$found" = "v$version" ] || older="$older, $title (you have ${found#v}, the pack has $version)"
        fi
    done < <(awk -F "$tab" -v zip="$zip" '$1 == zip' "$list")

    if [ -z "$missing" ]; then
        installed=$((installed + 1))
        [ -z "$older" ] || { echo "  ! different version: ${older#, }"; problems=$((problems + 1)); }
    elif [ "$have" -gt 0 ]; then
        echo "  ! $folder: only part of it is installed. Missing: ${missing#, }"
        problems=$((problems + 1))
    elif [ -e "$mods/$folder" ]; then
        echo "  ! $folder: there's already a folder with this name, but the mod isn't in it. Look at it, then remove it and run this again."
        problems=$((problems + 1))
    else
        rm -rf "$tmp/new" && mkdir "$tmp/new"
        unzip -q "$here/mods/$zip" -d "$tmp/new"
        mv "$tmp/new/$folder" "$mods/" # only when it's complete
        echo "  + $folder"
        added=$((added + 1))
    fi
done < <(cut -f 1 "$list" | uniq)

echo
echo "Done: $added installed now, $installed already there, $problems to check by hand."
