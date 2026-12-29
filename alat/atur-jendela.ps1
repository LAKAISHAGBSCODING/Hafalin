# Judul, ukuran, dan ikon jendela laptop. Aman dijalankan berulang.
$ErrorActionPreference = 'Stop'
$akar = Split-Path $PSScriptRoot -Parent
$runner = Join-Path $akar 'windows\runner'
$main = Join-Path $runner 'main.cpp'
$isi = [IO.File]::ReadAllText($main)
$isi = $isi.Replace('window.Create(L"hafalin"', 'window.Create(L"Hafalin"')
$isi = $isi.Replace('Win32Window::Size size(1280, 720);', 'Win32Window::Size size(1180, 800);')
[IO.File]::WriteAllText($main, $isi)
Copy-Item (Join-Path $PSScriptRoot 'app_icon.ico') (Join-Path $runner 'resources\app_icon.ico') -Force
Write-Output 'Jendela sudah diatur.'
