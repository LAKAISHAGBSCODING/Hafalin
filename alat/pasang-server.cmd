@echo off
setlocal
cd /d "%~dp0.."
set "PATH=C:\dev\flutter\bin;%PATH%"
title Pasang server sinkron Hafalin
where node >nul 2>nul
if errorlevel 1 (
  echo.
  echo   Node.js belum ada. Pasang dari https://nodejs.org lalu jalankan lagi.
  echo.
  pause
  exit /b 1
)
call flutter build web --release --no-web-resources-cdn
if errorlevel 1 (
  echo.
  echo   Versi web gagal dibuat. Baca pesan di atas.
  pause
  exit /b 1
)
node server\pasang.mjs %*
pause
