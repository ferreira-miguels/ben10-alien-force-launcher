@echo off
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Ben10.ps1" %*
exit /b %errorlevel%
