@echo off
title Hafalin di laptop
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hafalin-di-laptop.ps1"
if errorlevel 1 pause
