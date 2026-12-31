#!/bin/bash
# Gets StardewMods.zip, unzips it and installs the missing mods. The readme has the line to run it.
# It uses the zip in Downloads, or asks for the private link that the host sent.
set -euo pipefail
downloads="${STARDEW_DOWNLOADS:-$HOME/Downloads}"
link="${STARDEW_LINK:-}"
command -v unzip >/dev/null || { echo "This needs the program \"unzip\". Install it (for example: sudo apt install unzip) and run this again."; exit 1; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

is_pack() { unzip -l "$1" 2>/dev/null | grep 'stardew/mods/list.txt' >/dev/null; }

# links that open a web page, changed to download the file
direct() {
    local id
    case "$1" in
        *drive.google.com*)
            id="$(sed -nE 's#.*(/d/|[?&]id=)([A-Za-z0-9_-]+).*#\2#p' <<<"$1")"
            echo "https://drive.usercontent.google.com/download?id=$id&export=download&confirm=t" ;;
        *dropbox.com*) sed -E -e 's/([?&])dl=0/\1dl=1/' <<<"$1" ;;
        *) echo "$1" ;;
    esac
}

zip="" folder=""
if [ -z "$link" ]; then
    for file in "$downloads"/StardewMods*.zip; do # the newest one, because browsers add (1), (2)...
        if [ -f "$file" ] && { [ -z "$zip" ] || [ "$file" -nt "$zip" ]; } && is_pack "$file"; then zip="$file"; fi
    done
    if [ -z "$zip" ] && [ -f "$downloads/stardew/mods/list.txt" ]; then folder="$downloads/stardew"; fi # Safari unzips it
    if [ -z "$zip$folder" ]; then
        read -r -p "Paste the link to the mods and press Enter: " link || true
        [ -n "$link" ] || { echo "No link. Ask the host for it, and run this again."; exit 1; }
    fi
fi
if [ -n "$link" ]; then
    echo "Downloading the mods..."
    zip="$tmp/StardewMods.zip"
    if ! curl -fL --progress-bar -o "$zip" "$(direct "$link")" || ! is_pack "$zip"; then
        echo "That link didn't give the mods file."
        echo "Open it in your browser, download StardewMods.zip, and run this again. It will find the file in Downloads."
        exit 1
    fi
fi
if [ -z "$folder" ]; then
    echo "Using: $zip"
    unzip -q "$zip" -d "$tmp"
    folder="$tmp/stardew"
else
    echo "Using: $folder"
fi
bash "$folder/install.sh"
