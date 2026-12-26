@echo off
setlocal
title Stop Lunar Offline Backend
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0backend\stop-backend.ps1"
echo.
pause
