@echo off
REM ============================================================================
REM  As start-earth-server.bat, with BeamNG.Earth's engine patches for Windows
REM  (shorter stutters at ground swaps, steadier game speed, cloud settings).
REM  Earth can only apply them to a running game, so its window closes once the
REM  mod is installed and opens again when the game runs. It closes with the game.
REM  If anything misbehaves, use start-earth-server.bat: the same without patches.
REM ============================================================================
set "EARTH_ARGS=-Patches"
call "%~dp0start-earth-server.bat"
