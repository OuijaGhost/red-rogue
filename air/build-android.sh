#!/bin/bash
# Packs the game as an Android app (an .apk to install on a phone or tablet) with the Adobe AIR SDK.
# Nothing else is needed on the phone: AIR is packed inside the app.
#
#   AIR_HOME       the unpacked AIR SDK, from https://airsdk.wxlift.com (needs Java)
#   ANDROID_HOME   the Android SDK (platform and build tools), as Android Studio installs it
#
# Usage: AIR_HOME=/path/to/AIRSDK ANDROID_HOME=/path/to/Android/Sdk ./air/build-android.sh <game.swf> <output.apk>
#
# An app has to be signed: the same local certificate as build-air.sh is used (air/local-cert.p12,
# made on first use, kept out of the repository). Keep that file - an update must be signed with
# the same one, or the phone asks for the old app to be removed first.
# The game's art and sound have no separate licence - ask before sharing what this makes.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

: "${AIR_HOME:?set AIR_HOME to the AIR SDK folder}"
: "${ANDROID_HOME:?set ANDROID_HOME to the Android SDK folder}"
if [ $# -lt 2 ]; then
  echo "usage: build-android.sh <game.swf> <output.apk>" >&2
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
cp "$here/redrogue-android.xml" "$work/redrogue-android.xml"

rm -f "$out"
adt -package -target apk-captive-runtime -arch armv8 \
  -storetype pkcs12 -keystore "$cert" -storepass "$pass" \
  "$out" "$work/redrogue-android.xml" -platformsdk "$ANDROID_HOME" -C "$work" game.swf icons
echo "Made $out"
