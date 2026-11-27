@echo off
rem Copy this file to local-settings.cmd (same folder) and put your own paths in it.
rem local-settings.cmd is never committed. Play-WithShaders.cmd reads it at every start.

rem The folder of your own dump, the one that holds game_scarlett_master.exe:
set "VICTORY_GAME_DIR=X:\path\to\your\own\dump"

rem Optional: DS4Windows, started first so a PlayStation controller works (the layer reads XInput only):
rem set "DS4WINDOWS=X:\path\to\DS4Windows\DS4Windows.exe"

rem Optional, for PCs with more than 16 GB of RAM: the launcher's 720p display mode was chosen for
rem a 16 GB PC. Uncomment for the console's default 4K output (needs more memory):
rem set "VICTORY_DISPLAY_MODE=3840x2160"
