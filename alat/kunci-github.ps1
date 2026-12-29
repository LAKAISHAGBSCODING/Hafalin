# Menyalin kunci rilis ke papan klip, satu per satu, untuk ditempel ke Secrets
# GitHub. Isinya tidak ditampilkan dan tidak dikirim ke mana pun oleh skrip ini.
$ErrorActionPreference = 'Stop'
$android = Join-Path (Split-Path $PSScriptRoot -Parent) 'android'
$prop = Join-Path $android 'key.properties'
if (-not (Test-Path $prop)) { Write-Host '  android\key.properties tidak ditemukan.'; exit 1 }
$isi = [IO.File]::ReadAllText($prop).Trim()
$baris = $isi -split "`r?`n" | Where-Object { $_ -match '^\s*storeFile\s*=' } | Select-Object -Last 1
if (-not $baris) { Write-Host '  Lokasi keystore tidak ada di key.properties.'; exit 1 }
# Di file .properties, garis miring terbalik ditulis dua kali.
$jks = ($baris -replace '^\s*storeFile\s*=\s*', '').Trim().Replace('\\', '\').Replace('\:', ':')
if (-not [IO.Path]::IsPathRooted($jks)) { $jks = Join-Path (Join-Path $android 'app') $jks }
if (-not (Test-Path $jks)) { Write-Host "  Keystore tidak ditemukan: $jks"; exit 1 }

Write-Host ''
Write-Host '  Halaman Secrets GitHub akan terbuka. Tekan "New repository secret".'
Start-Process 'https://github.com/LAKAISHAGBSCODING/Hafalin/settings/secrets/actions'

Set-Clipboard ([Convert]::ToBase64String([IO.File]::ReadAllBytes($jks)))
Write-Host ''
Write-Host '  1 dari 2. Name:   KEYSTORE_BASE64'
Write-Host '            Secret: tempel (Ctrl+V), lalu Add secret.'
Read-Host '  Tekan Enter kalau sudah'

Set-Clipboard $isi
Write-Host ''
Write-Host '  2 dari 2. Name:   KEY_PROPERTIES'
Write-Host '            Secret: tempel (Ctrl+V), lalu Add secret.'
Read-Host '  Tekan Enter kalau sudah'

Set-Clipboard ' '
Write-Host ''
Write-Host '  Selesai, papan klip sudah dikosongkan.'
Write-Host '  Kalau riwayat papan klip Windows aktif, hapus juga lewat Win+V.'
