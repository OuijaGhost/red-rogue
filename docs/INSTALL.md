# Installing on other devices

For a Steam Deck, see the [Steam Deck guide](STEAM_DECK.md). Every file named here is on the
[releases page](https://github.com/OuijaGhost/red-rogue/releases/latest).

## Windows

There are two versions. The game is the same in both.

| | `RedRogue-windows-standalone.zip` | `RedRogue-windows-ruffle.zip` |
|---|---|---|
| Start it with | `RedRogue.exe` | `redrogue.cmd` |
| Best for | Keyboard | Controller (d-pad and buttons) |
| Runs in | Adobe AIR, which is packed inside | Ruffle, which is packed inside |
| As it starts | Shows an Adobe AIR splash screen | Opens a small minimised window |

Unzip the whole folder first, then run it from there. Nothing gets installed.

Windows may say it **protected your PC**, because the program is not signed by a registered company. If
you got the file from this page and want to run it, choose **More info**, then **Run anyway**.

The standalone version also reads controllers, sticks included, but that has not been tried with a real
one yet. To use the sticks with the Ruffle version, add `redrogue.cmd` to Steam as a non-Steam game.
Layouts for Xbox and PlayStation controllers are in [launch/steam-input](../launch/steam-input).

## Linux

Download `RedRogue-steamdeck.tar.gz`. With Steam closed, `install-steamdeck.sh` adds the game to Steam as
it does on a Deck. Without Steam, unpack it and run `./redrogue.sh`.

## Android

1. Download `RedRogue-android.apk` on the phone and open it.
2. Android asks whether to allow apps from this source, because it is not from the Play Store. Allow it
   if you are happy to, and go on.

The app is signed with this fork's own certificate. It needs a 64-bit phone, which nearly every recent
one is. Installing a newer version over it keeps your save. Removing the app deletes the save.

## Browser

You need [Python 3](https://www.python.org/downloads/). Nothing goes over the internet.

1. Unzip `RedRogue-web.zip`.
2. In that folder, run `python serve.py` and open the address it prints.

To play on a phone or tablet on the same network, run `python serve.py --lan` and open the address it
prints in the phone's browser. An iPhone has not been tried.
