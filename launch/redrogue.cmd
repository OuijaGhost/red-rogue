@echo off
rem Starts Red Rogue in the Ruffle desktop player with a game controller mapped to the
rem game's keys. For Windows.
rem
rem   launch\redrogue.cmd [game.swf]
rem
rem The game is looked for next to this script, then in ..\bin (where build.sh puts it).
rem Ruffle is looked for next to this script, then on the PATH. Set RUFFLE to use another.
rem Set REDROGUE_WINDOWED=1 to play in a window, or to a size such as 1280x536.
rem
rem Saves and settings are kept in the "saves" folder next to this script (the file is
rem saves\localhost\red_rogue.sol), so copying the whole folder takes them along.
rem Set REDROGUE_SAVES to keep them somewhere else.
rem
rem Screenshots, gifs, logs and epitaphs saved from the game's menu are written to the "files"
rem folder next to this script when the game is closed. Set REDROGUE_FILES to move it.
rem What Ruffle says while the game runs is kept from the last run in redrogue.log.
rem REDROGUE_ARGS is passed on to Ruffle as it is, for extra options.
rem
rem Controller: d-pad moves, A opens the menu (so does Start), and the other buttons are
rem the hot keys. Ruffle does not map sticks.
rem
rem Set REDROGUE_PAD=1 to have the game name controller buttons (a, b, lb) in its prompts
rem and menus in place of keys.

rem run in a minimised window: this script has to stay open until the game closes. It starts itself
rem again, and REDROGUE_MIN tells the second copy to carry on instead of doing the same
if not defined REDROGUE_MIN (
	set "REDROGUE_MIN=1"
	rem cmd /c, so that the minimised window closes when the game does
	start "Red Rogue" /min cmd /c ""%~f0" %*"
	exit /b
)
setlocal
set "HERE=%~dp0"

set "SWF=%~1"
if not defined SWF if exist "%HERE%game.swf" set "SWF=%HERE%game.swf"
if not defined SWF set "SWF=%HERE%..\bin\game.swf"
if not exist "%SWF%" (
	echo redrogue: no game found at %SWF% - run build.sh, or give the path of game.swf
	pause
	exit /b 1
)

if not defined RUFFLE if exist "%HERE%ruffle.exe" set "RUFFLE=%HERE%ruffle.exe"
if not defined RUFFLE for %%R in (ruffle.exe) do set "RUFFLE=%%~$PATH:R"
if not defined RUFFLE (
	echo redrogue: Ruffle not found - put ruffle.exe next to this script, or set RUFFLE
	pause
	exit /b 1
)

if not defined REDROGUE_SAVES set "REDROGUE_SAVES=%HERE%saves"
if not exist "%REDROGUE_SAVES%\localhost" mkdir "%REDROGUE_SAVES%\localhost" 2>nul
rem bring along a save made before the saves folder existed, from where Ruffle kept it
for %%S in ("%SWF%") do set "OLDSAVE=%LOCALAPPDATA%\ruffle\SharedObjects\localhost\%%~pnxS\red_rogue.sol"
if not exist "%REDROGUE_SAVES%\localhost\red_rogue.sol" if exist "%OLDSAVE%" copy /y "%OLDSAVE%" "%REDROGUE_SAVES%\localhost\red_rogue.sol" >nul
set "MODE=--fullscreen"
if defined REDROGUE_WINDOWED set "MODE=--width 1280 --height 720"
rem a size such as 1280x536 in place of 1
if defined REDROGUE_WINDOWED for /f "tokens=1,2 delims=x" %%W in ("%REDROGUE_WINDOWED%") do if not "%%X"=="" set "MODE=--width %%W --height %%X"
rem button names for the prompts only (key code:name). The -B options below do the mapping: change both
rem together, and in redrogue.sh too
if "%REDROGUE_PAD%"=="1" set "MODE=%MODE% -Ppad=32:a,70:b,90:x,88:y,67:lb,86:rb,77:lt,49:rt,50:back"

if not defined REDROGUE_FILES set "REDROGUE_FILES=%HERE%files"
if not exist "%REDROGUE_FILES%" mkdir "%REDROGUE_FILES%" 2>nul
if not defined REDROGUE_LOG set "REDROGUE_LOG=%HERE%redrogue.log"

rem the arrow keys always move, whatever keys the player has chosen in the game.
rem the rest are the game's default keys: space is the menu, f z x c v m 1 2 are hot keys
"%RUFFLE%" %MODE% --no-gui -Pautostart=1 -Pfiles=1 %REDROGUE_ARGS% --save-directory "%REDROGUE_SAVES%" ^
	-B d-pad-up=up -B d-pad-down=down -B d-pad-left=left -B d-pad-right=right ^
	-B south=space -B start=space ^
	-B east=f -B west=z -B north=x ^
	-B left-trigger=c -B right-trigger=v ^
	-B left-trigger2=m -B right-trigger2=key1 ^
	-B select=key2 ^
	"%SWF%" > "%REDROGUE_LOG%" 2>&1

rem files saved from the game come out of the player as lines of text: a name, then base64.
rem a large file comes in several lines with the same name, so each line is appended
powershell -NoProfile -Command "Get-Content -LiteralPath $env:REDROGUE_LOG | ForEach-Object { if ($_ -match 'REDROGUE-FILE ([A-Za-z0-9_-][A-Za-z0-9._-]*) ([A-Za-z0-9+/=]+)') { $p = Join-Path $env:REDROGUE_FILES $matches[1]; $b = [Convert]::FromBase64String($matches[2]); $s = [IO.File]::Open($p, 'Append'); $s.Write($b, 0, $b.Length); $s.Close() } }"
