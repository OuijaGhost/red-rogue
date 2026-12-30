# Red Rogue on a Steam Deck

It takes about five minutes, and you need no password.

## Install

1. **Go to the desktop.** Hold the power button and choose **Switch to Desktop**.
2. **Download the game.** Open the browser, go to the
   [releases page](https://github.com/OuijaGhost/red-rogue/releases/latest) and download
   `RedRogue-steamdeck.tar.gz`. Leave it in the **Downloads** folder.
3. **Close Steam.** Right-click the Steam icon at the bottom right of the screen, by the clock, and
   choose **Exit Steam**. Steam overwrites its list of games when it closes, so this matters.
4. **Run the installer.** Open the application menu at the bottom left, find **Konsole** and open it.
   Paste this line (right-click, **Paste**) and press Enter:

   ```sh
   tar xzf ~/Downloads/RedRogue-steamdeck.tar.gz -C ~/Downloads && ~/Downloads/RedRogue-steamdeck/install-steamdeck.sh
   ```

   It ends with `Installed to /home/deck/Games/RedRogue`.
5. **Go back.** Double-click **Return to Gaming Mode** on the desktop. Red Rogue is in your library
   under **Non-Steam**.

To type on the desktop, press **Steam + X** for the on-screen keyboard. The right trackpad is the mouse,
R2 is a click and L2 is a right-click.

## What the installer does

It copies the game to `Games/RedRogue` in your home folder and adds it to Steam, with its library
pictures and a controller layout. Games you already added to Steam stay, and a copy of the old list is
kept next to it. It needs no password and changes nothing else on the Deck.

You can delete the download and the unpacked folder afterwards.

## Buttons

| Button | Does |
|---|---|
| Left stick or d-pad | Move, climb, work the menus |
| A or Start | Menu |
| B | Shoot or throw |
| X | Search for traps and secrets |
| Y | Disarm a trap |
| L1 | Summon the minion |
| R1 | Jump |
| L2 | The minion shoots or throws |
| R2, View, L4, R4 | Free, for hot keys you choose in the game |
| Right stick or right trackpad | Mouse, R5 clicks |

Some of these only work once you have the right item or ability.

## Update

Do the same steps with the new download. Your save stays.

## Your save

It is in `Games/RedRogue/saves` in your home folder. Copy that folder to back it up. Screenshots and
gifs from the game's options go to `Games/RedRogue/files`.

The game saves when you enter a new area, not in between.

## Remove

1. In Steam, select Red Rogue, then the gear icon, **Manage**, **Remove non-Steam game**.
2. On the desktop, delete the `Games/RedRogue` folder. Your save is in there, so copy it first if you
   want to keep it.

## If something goes wrong

**"Steam is running. Close it first, then run this again."**
Closing the Steam window is not enough. Right-click its icon by the clock and choose **Exit Steam**,
wait a few seconds and run the line again.

**"No such file or directory"**
The download is not in `Downloads`, or the browser gave it another name, such as
`RedRogue-steamdeck(1).tar.gz`. Rename it to `RedRogue-steamdeck.tar.gz` and run the line again.

**The buttons or the left stick do nothing, or do the wrong thing**
On a new Steam account the installer cannot choose the layout by itself. Select Red Rogue, then the
controller icon, then the name of the current layout, and look under **Templates** for the Red Rogue
layout.

**The game does not start**
Please [open an issue](https://github.com/OuijaGhost/red-rogue/issues/new/choose) and attach
`Games/RedRogue/redrogue.log`.
