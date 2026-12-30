# How Red Rogue's code works

Start here if you want to change the game. This page gives the overall picture; the comments in
each file give the detail. Problems we already know about are in [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

The game is ActionScript 3, built with Apache Flex into one file, `game.swf`. That one file runs
in Ruffle (Steam Deck, Windows, web page) and is also packed with Adobe AIR (Windows program,
Android app). See [Building](../README.md#building).

## Where things are

| Path | What is in it |
|---|---|
| `src/Preloader.as` | The program's first class: a progress bar, then it creates `Game` |
| `src/Game.as` | The hub: start up, the frame loop, changing level, fitting the screen, touch input |
| `src/UserData.as` | Settings and the saved game |
| `src/com/robotacid/engine/` | Things that live in a level: characters, items, effects, traps, portals |
| `src/com/robotacid/level/` | Making levels: `MapBitmap` digs the rooms, `Map` furnishes them, `Content` decides what is found where |
| `src/com/robotacid/ai/` | Brains (what characters decide to do) and path finding |
| `src/com/robotacid/phys/` | Collisions and lines of sight |
| `src/com/robotacid/gfx/` | Drawing: `Renderer`, camera, lighting, particles |
| `src/com/robotacid/ui/` | Keyboard, controllers, text, dialogs, minimap, saving files |
| `src/com/robotacid/ui/menu/` | The menu system. `GameMenu` holds nearly every option |
| `src/com/robotacid/sound/` | Sound effects and music |
| `src/com/robotacid/engine/*.json` | Numbers and text: character and item stats, story, dreams |
| `src/assets/` | Art and sound. `assets.swc` holds the graphics that classes such as `RogueMC` come from |
| `launch/`, `air/` | Launchers and packaging for each platform |

Other people's libraries, best left alone: `com/adobe`, `org/bytearray`, `gfx/PNGEncoder.as`,
`util/MD5.as`, `util/LZW.as`. `src/Main.as` is not used by any of the build scripts.

## Starting up

1. `Preloader` waits for the file to load, calls `Game.fitView()` so the view has the right width,
   then creates `Game`. It must reach `Game` by name only, or the whole game would end up in the
   first frame and there would be nothing to show progress for.
2. `Game()` gives other classes their static `game` reference, loads the stats, then the settings
   and save, then creates the renderer. Each step uses the one before, so keep the order.
3. `Game.addedToStage()` sets up input and reads the launch flags: `autostart`, `pad`, `files`,
   `touch`, and for testing `debug`, `tour`, `selftest`.
4. `Game.init()` builds what is on screen for the current state. `Game.reset()` runs it again.

## One frame

`Game.main()` runs 30 times a second. Speeds and timers are counted in frames, so a different frame
rate would change how the game plays. In the `GAME` state the order is:

1. `CollisionWorld.main()`: everything moves and records what it touched
2. chaos walls
3. every character's `mapX`, `mapY` is updated to the tile it is on
4. the player, the balrog, items, then all other entities (their brains decide and set a speed
   that the next frame's step 1 uses)
5. explosions, effects, portals
6. sound, minimap, then `Renderer.main()` draws the picture

The current menu is updated in every state, even when it is hidden, because it also reads the hot keys.
`Game.state` is one of `GAME`, `MENU`, `DIALOG`, `TITLE`, `INSTRUCTIONS`, `EPILOGUE`, `UNFOCUSED`;
the level only moves in `GAME`.

## Changing level

`Game.setLevel(level, type)` does it all, and its order matters:

1. `Content.recycleLevel()` turns what is left on the old level into XML
2. the game is saved (**the only time progress is saved**, so quitting halfway through a level goes back
   to its entrance, and the first level cannot be continued until it has been left)
3. the lists are emptied and a new `Map` is made
4. background, collision, lighting, minimap, then the characters are placed

Set `Player.previousLevel`, `previousMapType` and `previousPortalType` before calling it: they decide
which way in the player arrives by.

A tile starts as a number in the map. `MapTileManager` keeps a window of live tiles around the view:
as a number scrolls in, `MapTileConverter` turns it into an object, and when that scrolls out the object
itself is put back in the map. So an object is built only once and remembers its state.

## Random numbers and seeds

There are two generators, and mixing them up breaks seeded games:

- `Map.random` follows the game's seed. The number and order of draws decide every later result, so an
  extra call while a level is being made changes all dungeons for existing seeds.
- `game.random` is for everything that does not need to repeat.

## Saving

`UserData.settings` holds options and what outlives a character (lore, the contents of the overworld and
underworld). `UserData.gameState` holds the current game. Both go in one shared object, `red_rogue`, so they
may only contain plain values and XML.

- An entity's `toXML()` must match what reads it back: `Content.XMLToEntity()`, `Game.setLevel()` and
  `InventoryMenuList.loadFromObject()`.
- The numbers for names (`Item.DAGGER`, `Character.ORC`) are positions in the JSON lists **and** are written
  in saves. Add new ones at the end, never renumber.
- Hot keys are saved as positions in the menu. Inserting an option in the middle of a list moves the ones
  after it and can break saved hot keys; add options at the end where you can.

## Coordinates

- Names starting with `map` (`mapX`) are tiles. Nearly everything else is pixels, 16 to a tile (`Game.SCALE`).
- The view is `Game.WIDTH` (320 to 576) by `Game.HEIGHT` (240, or up to 600 on an upright touch screen).
  Both change while the game runs, so read them when needed and do not copy them into constants.
- Anything placed from the edges or the middle of the view must be moved in `Game.resizeView()` or
  `placeVertical()`.

## Collisions

A `Collider` has bits in `properties` saying what it is and `ignoreProperties` saying what it passes through.
Only the moving one's `ignoreProperties` counts. The tiles are bits too, in `CollisionWorld.map`.
Ghosts and wall walkers use `FilterCollider`. Check that `collider.world` is set before calling
`removeCollider()`: removing something that is not there takes out an unrelated collider.

## One game, several players

Nothing may assume it runs in one particular player.

- AIR classes are looked up by name (`getDefinitionByName`), because the same file runs where they do not exist.
- `trace()` calls are stripped from builds, so an error only reported with `trace` is silent.
- Under Ruffle, files leave the game as `REDROGUE-FILE <name> <base64>` lines that the launchers write to disk.
  `FileManager.as`, `launch/redrogue.sh` and `launch/redrogue.cmd` must agree on that.
- Under Ruffle controller buttons arrive as keys, mapped by the launcher or by Steam. Under AIR `Gamepad.as`
  reads the controller. Either way the game sees `Key` codes.
- `Game.MOBILE` means on-screen buttons exist. On a computer `menuButton`, `searchButton`, `disarmButton` and
  `missileButton` are null.

## Common changes

- **A menu option**: follow the recipe at the top of `GameMenu.as`.
- **An effect or rune**: `Effect.as` (`apply`, `main`, `dismiss`) and also `Character.setStats()`, which adds
  the active effects again whenever the stats are worked out.
- **A character or item**: the JSON stats, the constant in `Character.as` or `Item.as`, its graphic, and the lists
  in `Content.as` that say how deep it is found.
- **A trap, critter or tile**: its class, and its number in `MapTileConverter.as`.

## Testing

There are no automated tests. What there is:

- GitHub Actions checks that every push builds.
- `debug=1` adds the debug menu and a frame counter. With it, `tour=N` makes the game walk itself down N
  levels, and `selftest=1` writes a small report and closes.
- With the Linux launcher: `REDROGUE_DEBUG=1 REDROGUE_TOUR=20 launch/redrogue.sh`

A tip for changes that should not alter the game, such as comments: compare the sources with the comments removed.
Do not rely on `game.swf` being identical, because this compiler's output can shift slightly when only comments
change.
