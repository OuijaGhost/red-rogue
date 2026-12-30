# How to play

## The basics

- **Attack** by walking into a monster. Landing on one knocks it back.
- **Up** picks things up, opens chests and reads writing on the walls.
- **Down** goes through a door or down the stairs.
- **The menu** has your inventory, actions such as searching, and the options. In a menu, right chooses
  and left goes back.
- Your **minion** follows and fights for you. You can give it things to wear and wield.

There are two ways to play, chosen when you start a new game. **Action RPG** runs in real time.
**Dogmatic** only moves time forward while you do something, like a classic roguelike.

The game saves when you enter a new area, and you go on from the entrance to that level.

## Controls

| | Keyboard | Controller | Steam Deck |
|---|---|---|---|
| Move, climb, menus | W A S D or arrows | d-pad | d-pad or left stick |
| Menu | Space | A or Start | A or Start |
| Shoot or throw | F | B | B |
| Search | Z | X | X |
| Disarm a trap | X | Y | Y |
| Summon the minion | C | LB | L1 |
| Jump | V | RB | R1 |
| Minion shoots or throws | M | LT | L2 |
| Free hot keys | 1 2 3 4 | RT, Back | R2, View, L4, R4 |
| Mouse | mouse | | right trackpad or right stick, R5 clicks |

Everything from "Shoot" to the free ones is a hot key. You can point a hot key at almost anything in the
menu, and change the keys themselves, under **options**.

Without Steam, a controller's sticks do nothing in Ruffle, which only passes on the d-pad and buttons.
Start the game from Steam and its layouts turn the sticks into keys.

### Touch

Swipe and hold to move and to work the menus. The buttons on the screen are the menu, search, disarm and
shoot, and appear when they are of use. With the phone upright there is also a joystick, which does the
same as swiping.

In a browser, add `?touch=1` or `?touch=0` to the address to turn this on or off.

## Picture options

- **Wide view** shows more of the level on a wide screen. Turn it off for the original width.
- **Sharp pixels** makes every pixel the same size, which can leave a border.
- **Smooth scaling** softens the picture when it is stretched.

## Saves

| Version | Where the save is |
|---|---|
| Steam Deck | `Games/RedRogue/saves` in your home folder |
| Linux, Windows with Ruffle | the `saves` folder next to the launcher |
| Windows standalone | `%APPDATA%\net.redrogue.RedRogue` |
| Android | inside the app, deleted with it |
| Browser | in that browser, for that address |

To carry a game between versions, copy the file `red_rogue.sol`. On the standalone version it goes in
`%APPDATA%\net.redrogue.RedRogue\Local Store\#SharedObjects`.

## Screenshots, gifs and logs

The options can save a screenshot, a gif of the last few seconds and the message log. They go to the
`files` folder next to the launcher, or to `Red Rogue` in Documents for the standalone version. With
Ruffle on Windows they appear once the game is closed.

## Settings for the launchers

`redrogue.sh` and `redrogue.cmd` read these environment variables:

| Variable | Does |
|---|---|
| `REDROGUE_WINDOWED=1` | Starts in a window. A size such as `1280x720` works too |
| `REDROGUE_SAVES` | Another folder for saves |
| `REDROGUE_FILES` | Another folder for screenshots and logs |
| `REDROGUE_PAD=1` or `0` | Names controller buttons in the prompts, or keys |
