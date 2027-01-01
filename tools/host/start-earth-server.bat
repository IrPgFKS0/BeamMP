@echo off
REM ============================================================================
REM  BeamNG.Earth + BeamMP COMBINED HOST  (without Earth: start-server.bat)
REM  1. starts the BeamNG.Earth app and waits until it is ready; its own updater
REM     offers new versions (answer in its window) and the app installs its mod
REM  2. updates the server's Earth plugin to the same version
REM  3. starts the host with start-server.bat, on the Earth map
REM  The Earth window stays open while you play; close it when you are done.
REM  start-earth-server-patched.bat does the same with Earth's engine patches.
REM  Keep the BeamNG.Earth exe in this folder; updates are downloaded here too.
REM ============================================================================
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0earth-update.ps1" %EARTH_ARGS%
if errorlevel 2 (
    pause
    exit /b 2
)
set "BEAMMP_MAP=/levels/beamng_earth/info.json"
call "%~dp0start-server.bat"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0earth-update.ps1" -AfterHost %EARTH_ARGS%
