#!/bin/sh
# Installs Red Rogue on a Steam Deck (or any Linux PC with Steam):
# copies the game, the launcher and Ruffle to ~/Games/RedRogue and adds it to Steam
# as a non-Steam game. Shortcuts that are already in Steam are kept.
#
# Put these next to this script before running it:
#   game.swf     the built game
#   ruffle       the Ruffle desktop player for Linux, from https://ruffle.rs/downloads
#   steam-art/   optional folder of library pictures (redrogue_p.png and so on)
#   steam-input/ optional, the Steam Deck controller layout from this folder
#
# Close Steam first. On a Deck: switch to Desktop Mode and exit Steam from its tray icon.

here=$(cd "$(dirname "$0")" && pwd)
dest=${REDROGUE_DIR:-$HOME/Games/RedRogue}

for f in game.swf ruffle redrogue.sh steam_shortcut.py; do
	if [ ! -f "$here/$f" ]; then
		echo "Missing next to this script: $f" >&2
		exit 1
	fi
done
if ! command -v python3 >/dev/null 2>&1; then
	echo "python3 is needed to add the Steam shortcut." >&2
	exit 1
fi
if pgrep -x steam >/dev/null 2>&1; then
	echo "Steam is running. Close it first, then run this again." >&2
	exit 1
fi

mkdir -p "$dest" || exit 1
cp "$here/game.swf" "$here/ruffle" "$here/redrogue.sh" "$dest/" || exit 1
chmod +x "$dest/ruffle" "$dest/redrogue.sh"

set -- "$dest/redrogue.sh"
if [ -d "$here/steam-art" ]; then set -- "$@" --art "$here/steam-art"; fi
layout="$here/steam-input/controller_neptune_red_rogue.vdf"
if [ -f "$layout" ]; then set -- "$@" --layout "$layout"; fi
python3 "$here/steam_shortcut.py" "$@" || exit 1
echo "Installed to $dest. Start Steam and look for Red Rogue under Non-Steam games."
