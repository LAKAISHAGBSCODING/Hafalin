@echo off
setlocal
cd /d "%~dp0.."
set "PATH=C:\dev\flutter\bin;%PATH%"
title Hafalin: perbarui versi web
set "LOG=%~dp0hasil-web.txt"
echo.
echo   Membuat versi web, sekitar 2-5 menit.
echo Hafalin web %date% %time% > "%LOG%"
call flutter build web --release --no-web-resources-cdn >> "%LOG%" 2>&1
if errorlevel 1 goto gagal
node server\pasang.mjs --diam
if errorlevel 1 goto gagal
echo OKE WEB >> "%LOG%"
echo   SELESAI.
pause
exit /b 0
:gagal
echo GAGAL >> "%LOG%"
echo.
echo   Belum berhasil. Catatannya ada di alat\hasil-web.txt
pause
exit /b 1
