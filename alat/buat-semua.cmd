@echo off
setlocal
cd /d "%~dp0.."
set "PATH=C:\dev\flutter\bin;%PATH%"
title Hafalin: perbarui semuanya
set "LOG=%~dp0hasil-apk.txt"
set "APK=build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
echo.
if not exist android\key.properties (
  echo   android\key.properties tidak ada, jadi APK tidak bisa ditandatangani.
  pause
  exit /b 1
)
echo   Biarkan jendela ini terbuka, sekitar 5-15 menit.
echo.
echo Hafalin %date% %time% > "%LOG%"
echo   1 dari 3  Membuat APK
call flutter build apk --release --split-per-abi --target-platform android-arm64 >> "%LOG%" 2>&1
if errorlevel 1 goto gagal
echo OKE APK >> "%LOG%"
if not exist build\rilis mkdir build\rilis
copy /y "%APK%" build\rilis\hafalin.apk > nul
echo   2 dari 3  Membuat versi web dan memperbarui server
call flutter build web --release --no-web-resources-cdn >> "%LOG%" 2>&1
if errorlevel 1 goto gagal
node server\pasang.mjs --diam
if errorlevel 1 goto gagal
echo OKE WEB >> "%LOG%"
echo   3 dari 3  Membuat ikon Hafalin di desktop
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hafalin-di-laptop.ps1"
if errorlevel 1 goto gagal
echo OKE LAPTOP >> "%LOG%"
echo.
echo   SELESAI. APK ada di build\rilis\hafalin.apk
echo.
pause
exit /b 0
:gagal
echo GAGAL >> "%LOG%"
echo.
echo   Berhenti karena ada yang gagal. Catatannya ada di alat\hasil-apk.txt
echo.
pause
exit /b 1
