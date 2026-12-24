#!/bin/sh
# Makes a folder that plays Red Rogue in a browser with no internet connection:
# the page, the game, Ruffle's web player and a small local server to open it with.
#
#   make-bundle.sh <ruffle-web-selfhosted.zip> <game.swf> <output folder>
#
# The zip is "ruffle-<version>-web-selfhosted.zip" from https://ruffle.rs/downloads
# The game's art and sound have no separate licence - ask before sharing the folder.

if [ $# -ne 3 ]; then
	echo "usage: make-bundle.sh <ruffle-web-selfhosted.zip> <game.swf> <output folder>" >&2
	exit 1
fi
here=$(cd "$(dirname "$0")" && pwd)
zip=$1; swf=$2; out=$3
for f in "$zip" "$swf"; do
	if [ ! -f "$f" ]; then echo "not found: $f" >&2; exit 1; fi
done
py=python3
command -v "$py" >/dev/null 2>&1 || py=python
if ! command -v "$py" >/dev/null 2>&1; then echo "python is needed to unpack the zip" >&2; exit 1; fi

mkdir -p "$out/ruffle" || exit 1
cp "$here/index.html" "$here/serve.py" "$out/" || exit 1
cp "$swf" "$out/game.swf" || exit 1
# only the player and its licences - by name, so nothing else in the zip is written anywhere
"$py" - "$zip" "$out/ruffle" <<'PY' || exit 1
import sys, zipfile, os
z = zipfile.ZipFile(sys.argv[1])
n = 0
for i in z.infolist():
    name = i.filename
    if "/" in name or "\\" in name:
        continue
    if name == "ruffle.js" or name.endswith(".wasm") or name.startswith("LICENSE"):
        with open(os.path.join(sys.argv[2], name), "wb") as f:
            f.write(z.read(i))
        n += 1
if not os.path.isfile(os.path.join(sys.argv[2], "ruffle.js")):
    sys.exit("ruffle.js is not in the zip - is it the web-selfhosted one?")
print("ruffle: %d files" % n)
PY
echo "Made $out. Run serve.py in it (python serve.py) to play."
