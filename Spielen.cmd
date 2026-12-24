@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\dev.ps1" play
if errorlevel 1 pause
