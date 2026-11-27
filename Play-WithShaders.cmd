@echo off
setlocal EnableExtensions
rem Builds every shader into the cache first (like a game's "compiling shaders" step),
rem then starts the game through Play-VIctory.cmd. Already-cached shaders are skipped.
rem Your own paths go in local-settings.cmd beside this file (never committed), e.g.
rem   set "VICTORY_GAME_DIR=X:\path\to\your\dump"
if exist "%~dp0local-settings.cmd" call "%~dp0local-settings.cmd"
if not defined VICTORY_GAME_DIR (
  echo Set VICTORY_GAME_DIR to your own dump folder, or put it in local-settings.cmd. 1>&2
  exit /b 2
)
if not defined VICTORY_CACHE_DIR set "VICTORY_CACHE_DIR=%LOCALAPPDATA%\VIctory\cache-pareto"
rem Keep up to 1 GB of title buffers on the card (default 512 MB on 12 GB cards).
rem Tested on the RTX 3060 12 GB: fits (10.0 of 10.8 GB), no crash.
if not defined VICTORY_CARD_BUFFERS_MB set "VICTORY_CARD_BUFFERS_MB=1024"
rem Wait at most 24 ms per frame for a pipeline still being made (default 500):
rem the draw pops in a little later instead of the frame stalling. Tested: worst frame 617 -> 363 ms.
if not defined VICTORY_PIPELINE_WAIT_MS set "VICTORY_PIPELINE_WAIT_MS=24"
rem Texture uploads on the recording thread: at most 24 ms a frame (code default 250 ms,
rem x3 while a backlog drains). Measured on the i7-10700 / RTX 3060 / 16 GB (median frame):
rem 250 ms 193 ms, 16 ms 169 ms with visible pop-in, 40 ms 207 ms. 24 ms sits between.
if not defined VICTORY_TEXTURE_STAGE_MS set "VICTORY_TEXTURE_STAGE_MS=24"
if not defined VICTORY_TEXTURE_CATCHUP set "VICTORY_TEXTURE_CATCHUP=0"
rem Held levels instead of levels on demand: texture host copies only from the level views show.
rem Profiled on this PC: card memory 10.6 -> 8.1 GB of 11 GB, texture copies 6.1 -> 3.4 GB,
rem gameplay median 155 -> 137 ms. (Play-VIctory.cmd turns levels on demand on unless set.)
if not defined VICTORY_LEVELS_ON_DEMAND set "VICTORY_LEVELS_ON_DEMAND=0"
rem Windows of title memory on a 1 MiB grid, not 4 MiB: they end nearer what is read.
rem Profiled here: windows 4.5 -> 2.3 GB, memory shared with the card 7.4 -> 5.1 GB, median 137 -> 129 ms.
if not defined VICTORY_WINDOW_KB set "VICTORY_WINDOW_KB=1024"
rem Root views' windows as the tail of their 4 MiB cell from the asked address on, not the
rem whole cell. Profiled here: at a cutscene windows went 2.4 -> 5.0 GB and the shared
rem budget (7.4 GB) ran out; those windows are what grew.
if not defined VICTORY_WINDOW_TAILS set "VICTORY_WINDOW_TAILS=1"
rem The display the console reports: 720p, not a 4K set (the default). The title sizes its
rem output to it. With 256 MB of windows on the card, profiled here: card memory 8.8 -> 7.7 GB,
rem peak shared memory in the first 5 minutes 6.5 -> 5.7 GB, frame time unchanged.
if not defined VICTORY_DISPLAY_MODE set "VICTORY_DISPLAY_MODE=1280x720"
if not defined VICTORY_CARD_WINDOWS_MB set "VICTORY_CARD_WINDOWS_MB=256"
rem Windows of title memory in private memory used in place, not copied (no refresh, no copy-back).
rem Profiled here at 720p: median frame 134 -> 119 ms, peak shared memory 5.7 -> 5.4 GB.
if not defined VICTORY_INPLACE set "VICTORY_INPLACE=1"
rem Leave out the heat-haze pass (731a39171b568298; foxhound leaves it out too: smeared blocks)
rem and the decal heap defragmentation (02384a60fda6f2d0, not translated here anyway).
if not defined VICTORY_LEAVE_OUT set "VICTORY_LEAVE_OUT=02384a60fda6f2d0,731a39171b568298"
rem PS5 controller: start DS4Windows (local-settings.cmd names it in DS4WINDOWS) unless it runs.
if defined DS4WINDOWS if exist "%DS4WINDOWS%" (
  tasklist /FI "IMAGENAME eq DS4Windows.exe" 2>nul | find /I "DS4Windows.exe" >nul || start "" "%DS4WINDOWS%"
)
set "exe=%~dp0target\release\victory.exe"
if not exist "%exe%" (
  echo Build it first: cargo build --release --locked -p victory 1>&2
  exit /b 2
)
echo Compiling shaders (first time takes several minutes)...
"%exe%" shaders "%VICTORY_GAME_DIR%"
if errorlevel 1 (
  echo Shader step failed; starting the game anyway. 1>&2
)
rem Record which GPU pipelines the game uses, and pre-build the ones earlier runs recorded.
if not defined VICTORY_PIPELINE_BOOK set "VICTORY_PIPELINE_BOOK=1"
echo Building GPU pipelines recorded by earlier runs...
"%exe%" warm --used
if errorlevel 1 (
  echo No recorded pipelines yet; they are recorded during this run. 1>&2
)
rem The game's log goes to logs\session-<time>.log (warnings and up), unless
rem VICTORY_LOG_FILE=0: then to this window as before.
if "%VICTORY_LOG_FILE%"=="0" (
  call "%~dp0Play-VIctory.cmd"
  exit /b %errorlevel%
)
if not exist "%~dp0logs" mkdir "%~dp0logs"
for /f %%t in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmmss"') do set "stamp=%%t"
set "logfile=%~dp0logs\session-%stamp%.log"
echo The game is starting. Its log: %logfile%
echo Keep this window open while you play; closing it ends the game.
call "%~dp0Play-VIctory.cmd" > "%logfile%" 2>&1
exit /b %errorlevel%
