@echo off
setlocal
title Tambah teman di Hafalin
cd /d "%~dp0.."
echo.
echo   Temanmu dapat data sendiri, terpisah dari datamu.
echo.
set "NAMA="
set /p "NAMA=  Nama temanmu (huruf saja): "
if not defined NAMA exit /b 1
node server\pasang.mjs tambah "%NAMA%" --diam
if errorlevel 1 goto akhir
echo.
echo   Kirim tautan ini HANYA ke temanmu:
node server\pasang.mjs tautan "%NAMA%"
:akhir
pause
