#!/bin/bash
# Builds bin/game.swf with the Apache Flex SDK (https://flex.apache.org), no FlashDevelop needed.
#
#   FLEX_HOME          the unpacked Apache Flex SDK (4.16.1 is known to work, needs Java)
#   PLAYERGLOBAL_HOME  a folder holding 32.0/playerglobal.swc (Adobe's Flash Player 32 API library)
#
# Usage: FLEX_HOME=/path/to/flex PLAYERGLOBAL_HOME=/path/to/player ./build.sh [output.swf]
set -euo pipefail
cd "$(dirname "$0")"

: "${FLEX_HOME:?set FLEX_HOME to the Apache Flex SDK folder}"
export PLAYERGLOBAL_HOME="${PLAYERGLOBAL_HOME:-$FLEX_HOME/frameworks/libs/player}"
OUT="${1:-bin/game.swf}"

if [ ! -f "$PLAYERGLOBAL_HOME/32.0/playerglobal.swc" ]; then
  echo "missing $PLAYERGLOBAL_HOME/32.0/playerglobal.swc" >&2
  exit 1
fi

# GameInput (controllers) needs Flash Player 11.8 or later, so build against the last player API
#
# -frame=start,Game puts the game's classes in the second frame, so the small Preloader in the first
# can show a progress bar while the rest loads. Game is therefore never named in Preloader's code.
# -omit-trace-statements drops every trace() call; FileManager looks the function up by name to keep
# the one it needs. No debug information goes in, so two builds of the same code differ only in the
# date stored in the file.
java -jar "$FLEX_HOME/lib/mxmlc.jar" \
  +flexlib="$FLEX_HOME/frameworks" \
  -target-player=32.0 -swf-version=32 \
  -source-path=src \
  -include-libraries=src/assets/assets.swc \
  -static-link-runtime-shared-libraries=true \
  -frame=start,Game \
  -default-size 640 480 -default-frame-rate 30 -default-background-color 0x000000 \
  -optimize=true -omit-trace-statements=true -warnings=false \
  -o "$OUT" src/Preloader.as
