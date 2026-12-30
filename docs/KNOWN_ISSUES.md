# Known issues

Problems found by reading the whole code while it was being commented. **None of them has been
reproduced in the running game yet**, so reproduce one before fixing it. Nearly all were in the original game too.

The original repository takes no changes from this fork, so please do not report these there.

Several fixes would change how the game plays or make old seeds give different dungeons. Those are marked
**[play]** and **[seed]**; they are a choice to make, not just a repair.

Places are given as file and function, because line numbers move.

## Read and confirmed in the code

### Can stop the game or lose something

- **The game can fail to start after the rogue's soul has been consumed** (`Game.consumedPlayerInit`).
  It hides `searchButton` and `disarmButton`, which only exist with on-screen buttons. On a computer or a
  Steam Deck that is an error, and since `playerConsumed` is kept in the settings it happens again at every
  start, before the controls are connected. Fix: check that they exist, as `clearInstructions` does.
- **An undead, hurt player in the doorway of the underworld portal causes an error every frame until healed**
  (`Portal.main`). It uses `character.debrisType` before `character` has been set; it should be `game.player`.
- **Saving can fail after the minion's soul was consumed in an earlier game** (`UserData.saveGameState`). It checks
  `gameState.minion` but then uses `game.minion`, which can be null.
- **Armour of indifference put through a portal rune is lost** (`Content`, the loop that equips monsters). It is taken
  off the list and then skipped, not left for a chest. **[seed]**

### Controls and menus

- **The default hot key 6, "minion shoot", does something else** (`UserData.initSettings`). Hot keys are stored as
  positions in the menu. The position was already one out in the original, and the options this fork added have moved
  it further: it now starts recording a hot key.
- **Saved hot keys go wrong when a menu changes** (`HotKeyMap.execute`). It is meant to find an option again by its
  name, but that never happens for hot keys loaded from a save. This also affects saves made before the fork
  added options.
- **"Set rng seed" needs a keyboard to leave** (`Menu.main`, the `MenuInputList` part). Touch has no way out, and a
  controller only by entering ten digits, if a button is mapped to one.
- The names of the comma and full stop keys are swapped (`Key.keyString`).

### Sound

- **Music can stay silent after quickly leaving the window and coming back** (`Game.changeMusic`,
  `SoundManager.fadeMusic`). While a track is still fading out it counts as the current one, so it is not
  started again.

### Rules

- **Bleed dart traps give light and not bleeding** (`Trap` constructor). `TELEPORT_DART` is tested twice where the
  second should be `BLEED_DART`. **[play]**
- **Taking off protection armour adds protection** (`Effect.dismiss`). It has the same signs as `apply`, so the bonus
  grows each time the armour is put on and off, until the stats are next worked out. **[play]**
- **Knives are never found, and the chaos helm is twice as common in its zone** (`Content.ARMOUR_ZONE_DECKS`). The
  list has `CHAOS_WAND`, a weapon, which has the same number as the helm. **[play] [seed]**
- **Coming home with the husband but without the amulet skips the "the end" question** (`Game.setLevel`). It reads
  `settings.husband`, which is never set; the flag is `gameState.husband`.
- **Lightning from a thrown xp rune aims at the player's own side** (`Missile.quickening`). It compares the
  kind of missile with kinds of character. **[play]**
- A kicked head hurts monsters below and to its left only when it is moving the other way
  (`Head.soccerCheck`, two contacts are swapped). **[play]**
- The death screen names the wrong place (`DeathMenu`, `Player.death`, `Minion.death`: `Map.getName` is called with
  its arguments the wrong way round).

## Reported by one reading, not checked again

- `Content`: loose items may all end up in one chest, as `chest.item.length` is missing its `()`.
- `Content`: a second underworld portal may appear on level 11 when a new game starts while the old one led to a
  pocket dungeon.
- `Effect.apply`: periodic armour effects fire at once, as `count` there is the parameter and not the field.
- `Effect.enchant`: the wizard hat's extra level may be added again on every load.
- `Effect.dismiss`: slow and haste from sources other than armour are not undone if removed early.
- `Effect`: polymorph may turn worn armour into a face that is not a `Face`, which leads to an error.
- `Character`, the mind flayer's attack: draining the player's level heals the player, who then gains the level back.
- `Explosion`: the loop counter is static, so an explosion set off by another can skip characters or hit them twice.
- `Sleep`: after one nightmare, waking from a later nap early may bring another.
- `Stone`: losing the minion during the ending in the underworld may cause an error.
- `Brain`: several distance and direction tests look wrong (`copyState`, `snipe`, `chase`), and `mapY + SCALE * 1.5`
  adds pixels to tiles, so that test never passes.
- `MapGraph.getPathAway`: fleeing characters may miss some ways out.
- `Horror.getSpawnLocation`: may never finish on a long ladder.
- `SoundManager.reserveChannel`: stops about half of the playing effects when one was needed.

## Structure: what is worth improving

In order of what they give for the effort.

1. **Find options by name, not position, in hot keys** (`HotKeyMap`, `UserData`, `IconButton`, `MissileButton`). Fixes
   the hot key problems above and makes adding options safe.
2. **One place for the arithmetic of effects.** `Effect.apply`, `main`, `dismiss` and `Character.setStats` each repeat
   it by hand, which is where several of the bugs come from. One `modifyStats(sign, levels)`.
3. **An automatic check of level making**: build the levels of a few fixed seeds and compare a checksum. Without it
   nobody can safely touch `MapBitmap`, `Map` or `Content`.
4. **Report errors in builds.** `resizeView`, `placeVertical` and `layoutButtons` in `Game` catch every error and only
   `trace` it, and `trace` is stripped. One failure silently skips the rest of the layout.
5. **Split the longest functions**: `Game.setLevel` (about 320 lines: loading characters, areas and the end of the game could
   be their own), `GameMenu.executeSelection` (about 500).
6. **Share what is copied**: `FilterCollider` repeats most of `Collider` and has drifted; `TitleMenu` repeats settings code
   from `GameMenu`; the damage sums are in `Character`, `Missile` and `Explosion`; the "null, one or an Array"
   handling of a map cell is in four places.
7. **Remove what is never used**: the crushing code, `CollisionWorld.addCollider`, `multiRender`, `XorRandom`
   and `create2DArray`. Search for each name first.
