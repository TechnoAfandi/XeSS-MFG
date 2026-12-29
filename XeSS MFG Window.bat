@echo off
REM Opens the window version. You can also drop a game folder or exe on this file.
set "XMFG_PATH=%~1"
set "XMFG_ACTION="
if not exist "%~dp0files\gui.ps1" (
    echo   ERROR  The files folder is missing. Extract the whole pack.
    pause
    exit /b 1
)
start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0files\gui.ps1"
