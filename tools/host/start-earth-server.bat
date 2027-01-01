@echo off
REM ============================================================================
REM  BeamNG.Earth + BeamMP COMBINED HOST
REM  1. starts the BeamNG.Earth app; its own updater installs new versions
REM  2. updates the server's plugin from Earth's server zip, if it is in Downloads
REM  3. starts the host with start-server.bat, as usual
REM  The Earth window stays open while you play; close it when you are done.
REM  Settings (folder of the Earth app): top of earth-update.ps1
REM  Without Earth: use start-server.bat directly.
REM ============================================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0earth-update.ps1"
if errorlevel 2 (
    pause
    exit /b 2
)
call "%~dp0start-server.bat"
