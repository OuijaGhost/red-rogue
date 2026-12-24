#!/bin/sh
# Starts Red Rogue in the Ruffle desktop player with a game controller mapped to the
# game's keys. For Linux and the Steam Deck.
#
#   launch/redrogue.sh [game.swf]
#
# The game is looked for next to this script, then in ../bin (where build.sh puts it).
# Ruffle is looked for next to this script, then on the PATH. Set RUFFLE to use another.
# Set REDROGUE_WINDOWED=1 to play in a window.
#
# Controller: d-pad moves, A opens the menu (so does Start), and the other buttons are
# the hot keys. Ruffle does not map sticks - on a Steam Deck, set the left stick to act
# as the d-pad in the Steam controller settings for this shortcut.
set -eu
here=$(cd "$(dirname "$0")" && pwd)

swf=${1:-}
if [ -z "$swf" ]; then
	if [ -f "$here/game.swf" ]; then swf="$here/game.swf"; else swf="$here/../bin/game.swf"; fi
fi
if [ ! -f "$swf" ]; then
	echo "redrogue: no game found at $swf - run build.sh, or give the path of game.swf" >&2
	exit 1
fi

ruffle=${RUFFLE:-}
if [ -z "$ruffle" ]; then
	if [ -x "$here/ruffle" ]; then ruffle="$here/ruffle"; else ruffle=$(command -v ruffle || true); fi
fi
if [ -z "$ruffle" ]; then
	echo "redrogue: Ruffle not found - put the ruffle program next to this script, or set RUFFLE" >&2
	exit 1
fi

if [ -n "${REDROGUE_WINDOWED:-}" ]; then
	set -- --width 1280 --height 720
else
	set -- --fullscreen
fi

# the arrow keys always move, whatever keys the player has chosen in the game.
# the rest are the game's default keys: space is the menu, f z x c v m 1 2 are hot keys
exec "$ruffle" "$@" --no-gui \
	-B d-pad-up=up -B d-pad-down=down -B d-pad-left=left -B d-pad-right=right \
	-B south=space -B start=space \
	-B east=f -B west=z -B north=x \
	-B left-trigger=c -B right-trigger=v \
	-B left-trigger2=m -B right-trigger2=key1 \
	-B select=key2 \
	"$swf"
