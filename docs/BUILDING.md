# Building

One compiled file, `game.swf`, is used by every version. The packages differ in what plays it.

## The game

You need Java, the [Apache Flex SDK](https://flex.apache.org) 4.16.1 and Adobe's
`playerglobal.swc` for Flash Player 32, placed at
`<flex>/frameworks/libs/player/32.0/playerglobal.swc`.

```sh
FLEX_HOME=/path/to/flex ./build.sh            # writes bin/game.swf
```

## The standalone Windows program

You also need the [AIR SDK](https://airsdk.wxlift.com). The
free licence shows an AIR splash screen as the program starts.

```sh
AIR_HOME=/path/to/AIRSDK ./air/build-air.sh bin/game.swf out/RedRogue
```

## The Android app

This also needs the Android SDK (platform and build tools):

```sh
AIR_HOME=/path/to/AIRSDK ANDROID_HOME=/path/to/Android/Sdk ./air/build-android.sh bin/game.swf out/RedRogue.apk
```

## The browser version

`launch/web/make-bundle.sh` makes a folder that needs no internet, from Ruffle's web-selfhosted zip
(<https://ruffle.rs/downloads>) and the built game:

```sh
./launch/web/make-bundle.sh ruffle-web-selfhosted.zip bin/game.swf out/web
```

## With Ruffle on Linux, a Steam Deck or Windows

Put `game.swf` and the Ruffle desktop player (<https://ruffle.rs/downloads>) next to the scripts in
`launch/`, then run `redrogue.sh` or `redrogue.cmd`. `install-steamdeck.sh` adds the game to Steam.

## The build check

Every push is built by GitHub Actions (`.github/workflows/build.yml`), which shows the
exact downloads and steps.

## Before you share a build

The art and music may be shared with the game on the author's terms: credit everyone, keep them together
with the game, and charge nothing. See [CREDITS](../CREDITS.md).
