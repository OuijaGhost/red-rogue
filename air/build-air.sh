#!/bin/bash
# Packs the game as its own program with the Adobe AIR SDK: a folder holding RedRogue.exe (or the
# Linux or macOS equivalent) that needs no Flash player and nothing installed. Controllers reach the
# game directly there, so sticks and the game's own controller menu work.
#
#   AIR_HOME   the unpacked AIR SDK, from https://airsdk.wxlift.com (needs Java)
#
# Usage: AIR_HOME=/path/to/AIRSDK ./air/build-air.sh <game.swf> <output folder>
#
# The program starts fullscreen; "RedRogue windowed" starts it in a window, and fullscreen can be
# changed in the game's options. A program has to be signed to be packed:
# a certificate is made on first use and kept in air/local-cert.p12, which stays out of the
# repository. It only says the package came from this computer.
# The game's art and sound have no separate licence - ask before sharing what this makes.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

: "${AIR_HOME:?set AIR_HOME to the AIR SDK folder}"
if [ $# -lt 2 ]; then
  echo "usage: build-air.sh <game.swf> <output folder>" >&2
  exit 1
fi
swf="$1"; out="$2"
[ -f "$swf" ] || { echo "not found: $swf" >&2; exit 1; }
adt() { java -jar "$AIR_HOME/lib/adt.jar" "$@"; }

cert="$here/local-cert.p12"
# not a secret: it only opens the certificate made just below, which never leaves this computer
pass="redrogue-local"
if [ ! -f "$cert" ]; then
  adt -certificate -cn "Red Rogue local build" -validityPeriod 25 2048-RSA "$cert" "$pass"
fi

# only what goes in the package is copied to a scratch folder, which is removed at the end
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$swf" "$work/game.swf"
cp -r "$here/icons" "$work/icons"
cp "$here/redrogue-app.xml" "$work/redrogue-app.xml"

# the output folder is replaced whole: do not point it at a folder that holds anything else
rm -rf "$out"
adt -package -storetype pkcs12 -keystore "$cert" -storepass "$pass" \
  -target bundle "$out" "$work/redrogue-app.xml" -C "$work" game.swf icons
echo "Made $out"
