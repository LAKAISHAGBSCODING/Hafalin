@echo off
setlocal
cd /d "%~dp0.."
set "PATH=C:\dev\flutter\bin;%PATH%"
title Hafalin: buat APK dan ganti kunci sinkron
set "LOG=%~dp0hasil-apk.txt"
echo.
if not exist android\key.properties (
  echo   android\key.properties tidak ada, jadi APK tidak bisa ditandatangani.
  pause
  exit /b 1
)
echo   1 dari 2  Membuat APK, sekitar 5-15 menit. Biarkan jendela ini terbuka.
echo Hafalin %date% %time% > "%LOG%"
call flutter build apk --release --split-per-abi --target-platform android-arm64 >> "%LOG%" 2>&1
if errorlevel 1 (
  echo GAGAL >> "%LOG%"
  echo             APK gagal dibuat. Catatannya sudah disimpan.
) else (
  echo OKE >> "%LOG%"
  echo             APK jadi.
)
echo.
echo   2 dari 2  Mengganti kunci sinkron
node server\pasang.mjs ganti saya
echo.
echo   SELESAI. Tautan di atas jangan difoto atau dikirim ke siapa pun.
echo.
pause
