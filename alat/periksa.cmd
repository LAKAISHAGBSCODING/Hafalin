@echo off
setlocal
cd /d "%~dp0.."
set "PATH=C:\dev\flutter\bin;%PATH%"
title Periksa Hafalin
set "LOG=%~dp0hasil-periksa.txt"
echo Hafalin %date% %time% > "%LOG%"
echo.
echo   Memeriksa Hafalin. Pertama kali bisa 10-20 menit.
echo   Biarkan jendela ini terbuka sampai ada tulisan SELESAI.
echo.
call :langkah "1 dari 7  Mengambil paket" flutter pub get
call :langkah "2 dari 7  Memeriksa kode" flutter analyze
call :langkah "3 dari 7  Menjalankan tes" flutter test --reporter expanded
echo   4 dari 7  Menyiapkan folder laptop
echo ===== 4 dari 7  Menyiapkan folder laptop >> "%LOG%"
if not exist windows\CMakeLists.txt call flutter create --platforms=windows --org com.lakaisha --project-name hafalin . >> "%LOG%" 2>&1
call :langkah "5 dari 7  Mengatur jendela" powershell -NoProfile -ExecutionPolicy Bypass -File alat\atur-jendela.ps1
call :langkah "6 dari 7  Membuat aplikasi laptop" flutter build windows --release
call :langkah "7 dari 7  Membuat versi web" flutter build web --release --no-web-resources-cdn
echo.
echo   SELESAI. Hasilnya di alat\hasil-periksa.txt
echo.
pause
exit /b 0
:langkah
echo   %~1
echo. >> "%LOG%"
echo ===== %~1 >> "%LOG%"
call %2 %3 %4 %5 %6 %7 %8 %9 >> "%LOG%" 2>&1
if errorlevel 1 (echo ===== GAGAL >> "%LOG%" & echo      gagal, lanjut dulu) else (echo ===== OKE >> "%LOG%")
exit /b 0
