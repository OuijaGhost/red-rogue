<p align="center">
  <img src="docs/images/title.png" alt="The Red Rogue title screen" width="640">
</p>

<p align="center">
  <b>Aaron Steed's platformer-roguelike, ready to play on a Steam Deck, a PC, an Android phone or in a browser.</b>
</p>

<p align="center">
  <a href="https://github.com/OuijaGhost/red-rogue/releases/latest">Download</a> ·
  <a href="docs/STEAM_DECK.md">Steam Deck guide</a> ·
  <a href="docs/INSTALL.md">Other devices</a> ·
  <a href="docs/PLAYING.md">How to play</a> ·
  <a href="CREDITS.md">Credits</a>
</p>

# Red Rogue

You go down into the Dungeons of Chaos with an undead minion at your side. The levels
are made anew for every game, and the menus are full of things to wear, wield and regret.

**Red Rogue was made by [Aaron Steed](http://robotacid.com) (code, art and design) and
Nathan Gallardo (sound and music).** It is their game. Thank you both
for making it, and thank you, Aaron, for sharing the source and for being kind about this fork.

This is a fan's fork. It exists because Flash Player is gone and the maintainer wanted to play Red
Rogue on a Steam Deck and a phone. The art, the sound, the music and the rules of the game are the
authors' and have not been changed. The original is at
[st33d/red-rogue](https://github.com/st33d/red-rogue) and [redrogue.net](http://www.redrogue.net).

> **Written with AI.** The code this fork adds was co-written with Claude, an AI coding assistant.
> Claude made none of the art, sound or music. [What that means](CREDITS.md#about-the-ai-co-author),
> so you can decide for yourself.

## Screenshots

| | |
|---|---|
| ![The rogue and her minion fight goblins while lightning strikes](docs/images/fight.png) | ![A deeper level where chaos eats the walls](docs/images/deeper.png) |
| ![The inventory menu](docs/images/inventory.png) | ![A wide 21:9 view of a level](docs/images/wide.png) |

On a phone, held either way:

<p>
  <img src="docs/images/phone-sideways.png" alt="On a phone held sideways, with buttons on the right" width="560">
  <img src="docs/images/phone-upright.png" alt="On a phone held upright, with a joystick and buttons under the picture" width="180">
</p>

## Play it on a Steam Deck

1. Hold the power button and choose **Switch to Desktop**.
2. Download [`RedRogue-steamdeck.tar.gz`](https://github.com/OuijaGhost/red-rogue/releases/latest)
   with the browser. Leave it in **Downloads**.
3. Right-click the Steam icon at the bottom right of the screen and choose **Exit Steam**.
4. Open **Konsole** from the application menu, paste this line and press Enter:

   ```sh
   tar xzf ~/Downloads/RedRogue-steamdeck.tar.gz -C ~/Downloads && ~/Downloads/RedRogue-steamdeck/install-steamdeck.sh
   ```

5. Double-click **Return to Gaming Mode**. Red Rogue is in your library under **Non-Steam**.

The [Steam Deck guide](docs/STEAM_DECK.md) has the buttons, updating, removing, and what to do if a
step does not work.

## Play it somewhere else

| On | Download | Then |
|---|---|---|
| Windows | `RedRogue-windows-standalone.zip` | Unzip it and run `RedRogue.exe` |
| Windows, with a controller | `RedRogue-windows-ruffle.zip` | Unzip it and double-click `redrogue.cmd` |
| Android | `RedRogue-android.apk` | Open the file and allow the install |
| Browser | `RedRogue-web.zip` | Unzip it, run `python serve.py` and open the address it prints |

All of them are on the [releases page](https://github.com/OuijaGhost/red-rogue/releases/latest).
[Installing on other devices](docs/INSTALL.md) goes through each one, with the warnings you may see.

## Controls in short

| | Keyboard | Steam Deck |
|---|---|---|
| Move, climb, work the menus | W A S D or arrows | left stick or d-pad |
| Menu | Space | A |
| Shoot or throw | F | B |
| Search for traps and secrets | Z | X |

Walk into monsters to attack them. Press up to pick things up and read, and down to go through a
door. In a menu, right chooses and left goes back. [All the controls](docs/PLAYING.md#controls).

## What this fork adds

- **Wide screens.** 16:10, 16:9 and 21:9 show more of the level instead of black bars.
- **Controllers.** Steam layouts for the Steam Deck, Xbox and PlayStation controllers, and the
  game's prompts name the buttons.
- **Touch.** On-screen buttons, and a joystick when the phone is upright.
- **No Flash Player.** The game runs in [Ruffle](https://ruffle.rs), or as its own Windows or Android
  program.
- **Your save in one place**, with screenshots and gifs saved to a folder.
- **Bug fixes** that do not change how the game plays. See the [changelog](CHANGELOG.md).

One rule of the controls is different: a fresh press of down leaves a level, where the original
wanted every other key released first.

## Help, ideas and problems

- Something is broken, or you have an idea: [open an issue](https://github.com/OuijaGhost/red-rogue/issues/new/choose).
  Please do not report problems with this fork to Aaron or Nathan.
- [Known issues](docs/KNOWN_ISSUES.md) may already have the answer.
- You want to help: see [CONTRIBUTING](CONTRIBUTING.md).

## For developers

| | |
|---|---|
| [Building](docs/BUILDING.md) | Compile the game and make each package |
| [Architecture](docs/ARCHITECTURE.md) | How the code is put together |
| [Known issues](docs/KNOWN_ISSUES.md) | Bugs, and what is worth improving |

The author's own notes on the game are in [README](README).

## Licence

The code is [GPL-3.0](licence.txt). The art, sound and music belong to their authors and have no
separate licence. Aaron Steed has [allowed forks to be shared](https://github.com/st33d/red-rogue/issues/15)
with them on these terms: everyone is credited, the art and music stay together with the game, and it
is free. Please keep to that if you share it on.
