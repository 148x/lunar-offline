@echo off
setlocal
title Start Lunar Offline Backend
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0backend\start-backend.ps1" -Port 443 -OpenFirewall
echo.
pause
