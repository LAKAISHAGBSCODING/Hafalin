# Membuat ikon Hafalin di desktop, lalu membukanya sudah dengan sambungannya.
# Ikonnya sendiri tidak berisi kunci.
$ErrorActionPreference = 'Stop'
$akar = Split-Path $PSScriptRoot -Parent
$berkas = Join-Path $akar 'server\pribadi\kunci.json'
if (-not (Test-Path $berkas)) {
  Write-Host '  Server sinkron belum dipasang. Jalankan pasang-server.cmd dulu.'
  exit 1
}
$data = [IO.File]::ReadAllText($berkas) | ConvertFrom-Json
$kunci = $data.orang.saya
if (-not $data.url -or -not $kunci) {
  Write-Host '  Tautan milikmu tidak ditemukan. Jalankan pasang-server.cmd dulu.'
  exit 1
}

# Edge atau Chrome bisa membuka web sebagai jendela aplikasi sendiri.
$calon = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
)
$browser = $calon | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) {
  Write-Host '  Edge atau Chrome tidak ditemukan.'
  exit 1
}

# Ikon disalin supaya tetap ada walaupun folder proyek dipindah.
$rumah = Join-Path $env:LOCALAPPDATA 'Hafalin'
New-Item -ItemType Directory -Force $rumah | Out-Null
$ikon = Join-Path $rumah 'hafalin.ico'
Copy-Item (Join-Path $PSScriptRoot 'app_icon.ico') $ikon -Force

$pintasan = (New-Object -ComObject WScript.Shell).CreateShortcut(
  (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Hafalin.lnk'))
$pintasan.TargetPath = $browser
$pintasan.Arguments = "--app=$($data.url)/"
$pintasan.IconLocation = $ikon
$pintasan.Description = 'Hafalin'
$pintasan.Save()

Start-Process $browser "--app=$($data.url)/#$kunci"
exit 0
