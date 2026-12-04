@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo Vexaronet - instalace
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0instalator\instalator.ps1"
if errorlevel 1 echo Instalace se nepovedla. Opiste prosim chybu vyse.
pause
