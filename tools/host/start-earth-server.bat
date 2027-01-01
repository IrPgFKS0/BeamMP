@echo off
REM ============================================================================
REM  BeamNG.Earth + BeamMP COMBINED HOST
REM  1. gets the newest BeamNG.Earth app and starts it; the app installs its mod
REM  2. updates the server's BeamNG.Earth plugin to the same version
REM  3. starts the host with start-server.bat, as usual
REM  The Earth window stays open while you play; close it when you are done.
REM  Settings (folder of the Earth app, dev or stable): top of earth-update.ps1
REM  Without Earth: use start-server.bat directly.
REM ============================================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0earth-update.ps1"
if errorlevel 2 (
    pause
    exit /b 2
)
call "%~dp0start-server.bat"
