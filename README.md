# Red Rogue

Red Rogue is a platformer-roguelike by Aaron Steed, with sound by Nathan Gallardo.
The original is at [st33d/red-rogue](https://github.com/st33d/red-rogue) and
[redrogue.net](http://www.redrogue.net). The author's own notes are in [README](README).

This fork makes the game comfortable to play today, on a Steam Deck, a PC or in a
browser, by running it in [Ruffle](https://ruffle.rs) instead of Flash Player. The art,
the sound and the rules of the game are the author's and are not changed.

## What the fork adds

- **Builds from the command line** with Apache Flex (`build.sh`). FlashDevelop is not needed.
- **Wide screens.** On 16:10, 16:9 and 21:9 the game shows more of the level instead of black
  bars, and the view follows the window as it is resized. "Wide view" in the options turns
  this off; "sharp pixels" scales by whole numbers and "smooth scaling" softens the
  stretched picture.
- **Controllers.** Launchers map a controller's d-pad and buttons to the game's keys, and
  Steam layouts for the Steam Deck, Xbox and PlayStation controllers add the sticks.
- **Button names.** With a controller the prompts and menus name buttons ("search (X)").
- **No Flash leftovers.** The game starts without "click to play" and the player's
  right-click menu is gone.
- **A standalone program.** `air/build-air.sh` packs the game with the Adobe AIR SDK into
  a folder with its own `RedRogue.exe`: no Flash player, nothing to install. Controllers
  reach the game directly there.
- **Saves in one place**, whatever folder the game is run from.

One input rule is different from the original: leaving a level used to need every key
released before pressing down. A fresh press of down is now enough, because a d-pad and
resting fingers make the old rule hard to meet.

## Playing

You need the built game (`game.swf`, see Building) and the Ruffle desktop player from
<https://ruffle.rs/downloads>.

| Where | How |
|---|---|
| Steam Deck, Linux | Put `game.swf` and `ruffle` in `launch/`, close Steam, run `launch/install-steamdeck.sh`. It adds Red Rogue to Steam and keeps the shortcuts you already have. |
| Linux without Steam | `launch/redrogue.sh` |
| Windows | Put `game.swf` and `ruffle.exe` next to `launch/redrogue.cmd` and double-click it. |
| Windows, standalone | Build it with `air/build-air.sh` (see Building) and run `RedRogue.exe`. It starts fullscreen; `RedRogue windowed` starts in a window. |
| Android | Build the app with `air/build-android.sh` (see Building) and install the `.apk`. It shows the on-screen buttons by itself. |
| Browser | Serve `launch/web/index.html` with `game.swf` next to it. For a folder that needs no internet, run `launch/web/make-bundle.sh` with Ruffle's web-selfhosted zip, then `python serve.py` in the folder it makes. |
| Phone or tablet | Run `python serve.py --lan` in that folder and open the address it prints in the phone's browser. On a touch screen the game shows its on-screen buttons. |

The launchers start fullscreen. Set `REDROGUE_WINDOWED=1` to play in a window.

## Controls

| | Keyboard | Controller | Steam Deck layout |
|---|---|---|---|
| Move, climb, menus | W A S D or arrows | d-pad | d-pad or left stick |
| Menu | Space | A or Start | A or Start |
| Hot keys 1 to 5 | F Z X C V | B X Y LB RB | B X Y L1 R1 |
| Hot keys 6 to 10 | M 1 2 3 4 | LT RT Back | L2 R2 View L4 R4 |
| Mouse | mouse | | right pad or right stick, R5 clicks |

On a touch screen (the web page on a phone or tablet) the game uses the controls of its
mobile version: swipe and hold to move and to work the menus, with buttons on screen for
the menu, disarm, search and shoot. Add `?touch=1` or `?touch=0` to the page's address to
choose.

A phone can be held either way, and turned while playing. Held upright, the picture keeps
the original 320 pixel width and grows downwards to fill the screen, showing more of the
level above and below. Under it are the buttons and an on-screen joystick, which works the
same swipe controls: push it the way you would swipe. Swiping anywhere else still works.

Walk into monsters to attack. Press up to collect and read, down to leave a level.
In menus, right chooses and left goes back. Keys can be changed in the game's options.

Ruffle itself only passes on a controller's d-pad and buttons, in every version so far,
so sticks need Steam: add the game to Steam as a non-Steam game and Steam turns the sticks
into keys. `launch/steam-input` has a layout for the Steam Deck and for Xbox 360, Xbox,
Xbox Elite, PS4, PS5 and DualSense Edge controllers, and the installer puts them in place.
On those, the left stick moves, clicking it is hot key 9, and the right stick (or the
PlayStation touchpad) is the mouse. Without Steam, use the d-pad.

## Saves

The launchers keep saves and settings in a `saves` folder next to the launcher
(`saves/localhost/red_rogue.sol`). Copy that folder to back up or move a game. Set
`REDROGUE_SAVES` to keep it somewhere else. A save made before this folder existed is
copied in the first time the launcher runs.

The standalone program keeps its save where Adobe AIR puts it, on Windows
`%APPDATA%\net.redrogue.RedRogue\Local Store\#SharedObjects\red_rogue.sol`. To carry a
game over from a launcher, copy `red_rogue.sol` there.

## Screenshots and logs

"Screenshot", "record gif animation", "save log" and the epitaph on the death menu write
into a `files` folder next to the launcher, with the date and time in the name. No file
window opens, so they work with a controller. On Windows the files appear when the game
is closed. Set `REDROGUE_FILES` to use another folder. What Ruffle printed during the
last run is in `redrogue.log`.

The standalone program writes them straight to a `Red Rogue` folder in Documents.

## Building

You need Java, the [Apache Flex SDK](https://flex.apache.org) 4.16.1 and Adobe's
`playerglobal.swc` for Flash Player 32, placed at
`<flex>/frameworks/libs/player/32.0/playerglobal.swc`.

```sh
FLEX_HOME=/path/to/flex ./build.sh            # writes bin/game.swf
```

For the standalone program you also need the [AIR SDK](https://airsdk.wxlift.com). The
free licence shows an AIR splash screen as the program starts.

```sh
AIR_HOME=/path/to/AIRSDK ./air/build-air.sh bin/game.swf out/RedRogue
```

The Android app also needs the Android SDK (platform and build tools):

```sh
AIR_HOME=/path/to/AIRSDK ANDROID_HOME=/path/to/Android/Sdk ./air/build-android.sh bin/game.swf out/RedRogue.apk
```

Every push is built by GitHub Actions (`.github/workflows/build.yml`), which shows the
exact downloads and steps.

## Working on the code

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) explains how the game is put together and where to make common
changes. [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md) lists known problems and what is worth improving.
The source files are commented throughout.

## Not done yet

- The game's own controller menu needs a player that reports controllers to the game.
  Ruffle does not, so under Ruffle the launchers and the Steam layout do the mapping.
  The standalone program does, but it has not been tried with a real controller yet.
- The Android app runs (tried on a Pixel 7). Its picture is put together by the phone's
  graphics chip, which keeps the processor use down but smooths the pixels and the lighting.
  Sound, rotation and long sessions have not been checked there.
- An iPhone app. The AIR SDK can make one, but only on a Mac with an Apple developer account.

## Credits

- **Aaron Steed** ([robotacid.com](http://robotacid.com)): code, art and design of Red Rogue.
- **Nathan Gallardo** ([nategallardo.co](https://www.nategallardo.co)): sound and music.
- **OuijaGhost** ([this fork](https://github.com/OuijaGhost/red-rogue)): the changes listed
  under "What the fork adds". They were written with an AI coding assistant (Claude) and
  tested on the maintainer's own devices.

If something in this fork is broken, report it
[here](https://github.com/OuijaGhost/red-rogue/issues), not to the game's authors. The
original repository is kept as it was and takes no changes from this fork.

The same three names are in the game, under "credits" in the menu.

## Licence

The code is GPL-3.0, see [licence.txt](licence.txt). The art and sound carry no separate
licence and belong to their authors. Aaron Steed has
[allowed](https://github.com/st33d/red-rogue/issues/15) forks to be shared, with the art
and music, on these terms: every author is credited, the fork's maintainer included; the
art and music go out together with the game or its repository, not on their own; and it
is free.
