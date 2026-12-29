@echo off
title Pasang alat pembuat aplikasi laptop
echo.
echo   Memasang Visual Studio Build Tools dari Microsoft, bagian C++.
echo   Ukurannya beberapa GB dan butuh internet. Setujui kalau Windows bertanya.
echo.
winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --add Microsoft.VisualStudio.Component.VC.ATL --includeRecommended"
echo.
echo   Kalau tidak ada pesan error, jalankan periksa.cmd lagi.
echo.
pause
