@echo off
setlocal EnableExtensions DisableDelayedExpansion
title XeSS MFG Installer
REM Usage: Install.bat ["game folder or game exe"] [install^|uninstall]   (second argument = no questions)
REM The work is done by files\installer.ps1. Paths go through variables so any folder name is safe.
set "XMFG_PATH=%~1"
set "XMFG_ACTION=%~2"
set "XMFG_PS1=%~dp0files\installer.ps1"
if not exist "%XMFG_PS1%" (
    echo.
    echo   ERROR  The files folder is missing next to Install.bat. Extract the whole pack.
    echo.
    if not defined XMFG_ACTION pause
    exit /b 1
)
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%XMFG_PS1%"
set "XMFG_RC=%ERRORLEVEL%"
echo.
if not defined XMFG_ACTION pause
exit /b %XMFG_RC%
