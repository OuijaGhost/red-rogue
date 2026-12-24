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
  bars. "Wide view" in the options turns this off; "sharp pixels" scales by whole numbers
  and "smooth scaling" softens the stretched picture.
- **Controllers.** Launchers map a controller's d-pad and buttons to the game's keys, and
  a Steam Deck layout adds the sticks, back buttons and a mouse pad.
- **Button names.** With a controller the prompts and menus name buttons ("search (X)").
- **No Flash leftovers.** The game starts without "click to play" and the player's
  right-click menu is gone.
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
| Browser | Serve `launch/web/index.html` with `game.swf` next to it. |

The launchers start fullscreen. Set `REDROGUE_WINDOWED=1` to play in a window.

## Controls

| | Keyboard | Controller | Steam Deck layout |
|---|---|---|---|
| Move, climb, menus | W A S D or arrows | d-pad | d-pad or left stick |
| Menu | Space | A or Start | A or Start |
| Hot keys 1 to 5 | F Z X C V | B X Y LB RB | B X Y L1 R1 |
| Hot keys 6 to 10 | M 1 2 3 4 | LT RT Back | L2 R2 View L4 R4 |
| Mouse | mouse | | right pad or right stick, R5 clicks |

Walk into monsters to attack. Press up to collect and read, down to leave a level.
In menus, right chooses and left goes back. Keys can be changed in the game's options.

Ruffle itself only passes on a controller's d-pad and buttons. Sticks work on a Steam
Deck, or with any controller through Steam's controller settings, where the layout in
`launch/steam-input` turns them into keys.

## Saves

The launchers keep saves and settings in a `saves` folder next to the launcher
(`saves/localhost/red_rogue.sol`). Copy that folder to back up or move a game. Set
`REDROGUE_SAVES` to keep it somewhere else. A save made before this folder existed is
copied in the first time the launcher runs.

## Screenshots and logs

"Screenshot", "record gif animation", "save log" and the epitaph on the death menu write
into a `files` folder next to the launcher, with the date and time in the name. No file
window opens, so they work with a controller. On Windows the files appear when the game
is closed. Set `REDROGUE_FILES` to use another folder. What Ruffle printed during the
last run is in `redrogue.log`.

## Building

You need Java, the [Apache Flex SDK](https://flex.apache.org) 4.16.1 and Adobe's
`playerglobal.swc` for Flash Player 32, placed at
`<flex>/frameworks/libs/player/32.0/playerglobal.swc`.

```sh
FLEX_HOME=/path/to/flex ./build.sh            # writes bin/game.swf
```

Every push is built by GitHub Actions (`.github/workflows/build.yml`), which shows the
exact downloads and steps.

## Not done yet

- Changing the window's shape while the game runs keeps the view width chosen at start.
- The game's own controller menu needs a player that reports controllers to the game.
  Ruffle does not, so under Ruffle the launchers and the Steam layout do the mapping.
- Standalone Windows and Android builds.

## Licence

The code is GPL-3.0, see [licence.txt](licence.txt). The art and sound carry no separate
licence; they belong to their authors, so please ask before sharing builds that include them.
