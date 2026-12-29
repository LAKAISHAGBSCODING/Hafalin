@echo off
setlocal
title Ganti kunci sinkron Hafalin
cd /d "%~dp0.."
echo.
echo   Tautan lama orang itu tidak berlaku lagi setelah ini, dan
echo   perangkatnya perlu disambungkan ulang.
echo.
set "NAMA="
set /p "NAMA=  Nama temanmu (kosongkan untuk dirimu sendiri): "
if not defined NAMA set "NAMA=saya"
node server\pasang.mjs ganti "%NAMA%" --diam
if errorlevel 1 goto akhir
echo.
echo   Tautan baru. Jangan ditempel di tempat umum:
node server\pasang.mjs tautan "%NAMA%"
:akhir
pause
