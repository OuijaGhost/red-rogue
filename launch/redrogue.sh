#!/bin/sh
# Starts Red Rogue in the Ruffle desktop player with a game controller mapped to the
# game's keys. For Linux and the Steam Deck.
#
#   launch/redrogue.sh [game.swf]
#
# The game is looked for next to this script, then in ../bin (where build.sh puts it).
# Ruffle is looked for next to this script, then on the PATH. Set RUFFLE to use another.
# Set REDROGUE_WINDOWED=1 to play in a window, or to a size such as 1280x536.
#
# Saves and settings are kept in the "saves" folder next to this script (the file is
# saves/localhost/red_rogue.sol), so copying the whole folder takes them along.
# Set REDROGUE_SAVES to keep them somewhere else.
#
# Controller: d-pad moves, A opens the menu (so does Start), and the other buttons are
# the hot keys. Ruffle does not map sticks. On a Steam Deck the layout in
# launch/steam-input does (install-steamdeck.sh installs it): it turns the sticks, d-pad
# and buttons into the game's keys.
#
# The game names controller buttons in its prompts and menus when a controller is plugged
# in or this is a Steam Deck. Set REDROGUE_PAD=0 to keep key names, or =1 to force buttons.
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
	case "$REDROGUE_WINDOWED" in
	[0-9]*x[0-9]*) set -- --width "${REDROGUE_WINDOWED%%x*}" --height "${REDROGUE_WINDOWED#*x}" ;;
	*) set -- --width 1280 --height 720 ;;
	esac
else
	set -- --fullscreen
fi

saves=${REDROGUE_SAVES:-$here/saves}
if mkdir -p "$saves/localhost" 2>/dev/null && [ -w "$saves/localhost" ]; then
	# bring along a save made before the saves folder existed, from where Ruffle kept it
	if [ ! -f "$saves/localhost/red_rogue.sol" ]; then
		swfdir=$(cd "$(dirname "$swf")" && pwd)
		old="${XDG_DATA_HOME:-$HOME/.local/share}/ruffle/SharedObjects/localhost$swfdir/$(basename "$swf")/red_rogue.sol"
		if [ -f "$old" ]; then cp "$old" "$saves/localhost/red_rogue.sol"; fi
	fi
	set -- "$@" --save-directory "$saves"
fi

# which controller button sits on which key (key code:name), for the game's prompts. This only names
# the buttons: the -B options at the end (or the Steam layout, on a Deck) do the mapping, so change
# both together, and in redrogue.cmd too
pad=${REDROGUE_PAD:-}
if [ -z "$pad" ]; then
	if [ "${SteamDeck:-}" = 1 ] || ls /dev/input/js* >/dev/null 2>&1; then pad=1; else pad=0; fi
fi
if [ "$pad" = 1 ]; then
	if [ "${SteamDeck:-}" = 1 ]; then
		set -- "$@" -Ppad=32:a,70:b,90:x,88:y,67:l1,86:r1,77:l2,49:r2,50:view,51:l4,52:r4
	else
		set -- "$@" -Ppad=32:a,70:b,90:x,88:y,67:lb,86:rb,77:lt,49:rt,50:back
	fi
fi

# for testing: the game's debug menu and fps counter
if [ "${REDROGUE_DEBUG:-}" = 1 ]; then set -- "$@" -Pdebug=1 -Ptour="${REDROGUE_TOUR:-0}"; fi

# what Ruffle says while the game runs is kept from the last run, to look at after a problem
log=${REDROGUE_LOG:-$here/redrogue.log}
if ! : > "$log" 2>/dev/null; then log=/dev/null; fi

# screenshots, gifs, logs and epitaphs saved from the game's menu come out of the player as lines
# of text (a name, then the contents in base64). They are written to the "files" folder next to
# this script, so no file window has to be worked with a controller. Set REDROGUE_FILES to move it.
files=${REDROGUE_FILES:-$here/files}
collect() {
	while IFS= read -r line; do
		case "$line" in
		*"REDROGUE-FILE "*)
			rest=${line#*REDROGUE-FILE }
			name=$(printf %s "${rest%% *}" | tr -cd 'A-Za-z0-9._-')
			case "$name" in ""|.*) continue ;; esac
			data=${rest#* }
			# appended, not overwritten: a large file comes in several lines with the same name.
			# stop at the first character that is not base64 (the player may end a line with colour codes)
			printf %s "${data%%[!A-Za-z0-9+/=]*}" | base64 -d >> "$files/$name" 2>/dev/null
			;;
		*) printf '%s\n' "$line" >> "$log" ;;
		esac
	done
}
if command -v base64 >/dev/null 2>&1 && mkdir -p "$files" 2>/dev/null && [ -w "$files" ]; then
	set -- "$@" -Pfiles=1
else
	collect() { cat >> "$log"; }
fi

# the arrow keys always move, whatever keys the player has chosen in the game.
# the rest are the game's default keys: space is the menu, f z x c v m 1 2 are hot keys
#
# REDROGUE_ARGS is passed on to Ruffle as it is, for extra options
# shellcheck disable=SC2086
"$ruffle" "$@" ${REDROGUE_ARGS:-} --no-gui -Pautostart=1 \
	-B d-pad-up=up -B d-pad-down=down -B d-pad-left=left -B d-pad-right=right \
	-B south=space -B start=space \
	-B east=f -B west=z -B north=x \
	-B left-trigger=c -B right-trigger=v \
	-B left-trigger2=m -B right-trigger2=key1 \
	-B select=key2 \
	"$swf" 2>&1 | collect
