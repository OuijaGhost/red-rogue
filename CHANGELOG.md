# Changelog

Changes made by this fork. The game itself is version 1.1.0, as Aaron Steed left it in 2019.

## 1.1.0-fork.1

### Added

- Wide view for 16:10, 16:9 and 21:9 screens, which follows the window as it is resized.
- Sharp pixels and smooth scaling options.
- Controller support: Steam layouts for the Steam Deck, Xbox and PlayStation controllers, button names in
  the prompts, and a menu to change the buttons in the standalone version.
- A Steam Deck installer that keeps the shortcuts you already have.
- A standalone Windows program and an Android app.
- A browser version that needs no internet.
- Touch controls with larger buttons, and an upright layout with an on-screen joystick.
- Saves, screenshots, gifs and logs kept in folders, with no file window.
- Credits for the fork, its AI co-author included.
- Comments throughout the source, an architecture guide and a list of known issues.

### Changed

- A fresh press of down leaves a level. The original wanted every other key released first.
- The game starts without "click to play" outside the browser, and Flash's right-click menu is gone.
- It always runs in high quality.

### Fixed

None of these change how the game plays.

- The game failed to start after the rogue's soul had been consumed.
- Errors in the underworld portal for a hurt, undead player, when saving after the minion's soul had been
  consumed, and when a hot key was pressed while its menu was locked.
- Hot key 6 went to the wrong option. Saved hot keys now follow the option's name, not its position.
- "Set rng seed" could not be left without a keyboard. Typing a seed still needs one.
- Music could stay silent after leaving the window and coming back.
- The epitaph named the wrong place, and the comma and full stop keys had each other's names.
