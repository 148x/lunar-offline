@echo off
setlocal
title Lunar Offline Windows Setup

echo ============================================================
echo  Lunar Client offline setup
echo ============================================================
echo.
echo Close the Lunar Client launcher and game before continuing.
echo.

set "OFFLINE_USERNAME="
set "BACKEND_IP="
set "EXTRA_HOST="
set /p "OFFLINE_USERNAME=Choose your username (3-16 letters, numbers, underscore): "
set /p "BACKEND_IP=Backend IPv4 address (e.g. 203.0.113.10 or 127.0.0.1): "
set /p "EXTRA_HOST=Extra server hostname (leave blank for Mineberry): "

if "%OFFLINE_USERNAME%"=="" (
    echo Username cannot be empty.
    pause
    exit /b 1
)
if "%BACKEND_IP%"=="" (
    echo Backend IP cannot be empty.
    pause
    exit /b 1
)

if "%EXTRA_HOST%"=="" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\Setup-LunarClient.ps1" -Username "%OFFLINE_USERNAME%" -BackendIp "%BACKEND_IP%"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\Setup-LunarClient.ps1" -Username "%OFFLINE_USERNAME%" -BackendIp "%BACKEND_IP%" -ExtraHosts "%EXTRA_HOST%"
)
set "SETUP_RC=%ERRORLEVEL%"

echo.
if not "%SETUP_RC%"=="0" (
    echo Setup failed with code %SETUP_RC%.
) else (
    echo Setup finished. Start Lunar Client, select Minecraft 1.8.9 or 26.x, and join play.mineberry.org.
)
echo.
pause
exit /b %SETUP_RC%
