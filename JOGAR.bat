@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0convergencia\instalar-e-jogar.ps1"
if errorlevel 1 pause
