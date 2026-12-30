# Credits

## Red Rogue

- **Aaron Steed** ([robotacid.com](http://robotacid.com)): code, art and design.
- **Nathan Gallardo**: sound and music. (His site, nategallardo.co, was offline in December 2026.)

Red Rogue is their work. The original is at [st33d/red-rogue](https://github.com/st33d/red-rogue) and
[redrogue.net](http://www.redrogue.net).

## This fork

- **OuijaGhost**: maintainer. Decided what to change and tested it.
- **Claude**, an AI coding assistant made by Anthropic: co-author of the fork's code and documentation.

The same names are in the game, under "credits" in the menu.

## About the AI co-author

Aaron Steed asked that this be made clear, so that people can use their own judgement.

- **What Claude did:** wrote the code this fork adds, the comments in the source, and these pages,
  as asked by OuijaGhost.
- **What Claude did not do:** make or change any of the game's art, sound or music. Every art and sound
  file is exactly as Aaron left it, which you can check:

  ```sh
  git diff --stat 5fef5ef HEAD -- src/assets
  ```

  `5fef5ef` is his last commit, and the command prints nothing. All the art, sound and music is in that
  folder.
- **What Claude saw:** screenshots of the game while testing, and the pictures made for this fork. The
  maintainer's account is set not to allow chats and coding sessions to be used to train Anthropic's AI
  models.
- **Where a new picture was needed:** the app icon and the Steam library pictures are the game's own title
  letters, laid out by a script. The touch joystick is a few lines drawn by the code. The screenshots are
  the game itself, taken with a test build.
- **How it was tested:** on a Steam Deck, a Windows PC and two Pixel phones. Much of that testing was
  automatic. Bugs are possible, and [known issues](docs/KNOWN_ISSUES.md) lists the ones found.
- **What it means later:** the maintainer is not an ActionScript programmer and relies on the assistant to
  fix things. If that stops being possible, so may the fixes. The code is commented throughout and
  [explained](docs/ARCHITECTURE.md) so that a person can take it over.

If you would rather not use software made this way, the original is free of it.

## Also used

- [Ruffle](https://ruffle.rs), the Flash Player emulator that runs the game (MIT or Apache 2.0).
- [Apache Flex](https://flex.apache.org) to compile it, and the [Adobe AIR SDK](https://airsdk.wxlift.com)
  for the standalone versions.

## Sharing it

Aaron Steed has [allowed forks to be shared](https://github.com/st33d/red-rogue/issues/15) with the art and
music, if everyone is credited, the art and music stay together with the game or its repository, and it is
free.
