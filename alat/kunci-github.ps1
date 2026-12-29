# Memasang kunci rilis ke Secrets GitHub, lalu menjalankan pembuatan APK.
# Kunci dibaca dari laptop ini dan langsung dikirim ke GitHub lewat aplikasi
# resminya (gh). Isinya tidak ditampilkan. Aman dijalankan berulang.
$ErrorActionPreference = 'Stop'
$repo = 'LAKAISHAGBSCODING/Hafalin'
# Tanpa penanda BOM, supaya kuncinya terkirim persis.
try { [Console]::InputEncoding = New-Object Text.UTF8Encoding $false } catch { }

function Berhenti($pesan) {
  Write-Host ''
  Write-Host "  $pesan"
  exit 1
}

function Cari-Gh {
  $g = Get-Command gh -ErrorAction SilentlyContinue
  if ($g) { return $g.Source }
  if ($env:ProgramFiles) {
    $p = Join-Path $env:ProgramFiles 'GitHub CLI\gh.exe'
    if (Test-Path $p) { return $p }
  }
  return $null
}

function Kirim-Secret($nama, [byte[]]$isi) {
  $info = New-Object System.Diagnostics.ProcessStartInfo
  $info.FileName = $gh
  $info.Arguments = "secret set $nama --repo $repo"
  $info.UseShellExecute = $false
  $info.RedirectStandardInput = $true
  $p = [System.Diagnostics.Process]::Start($info)
  $p.StandardInput.BaseStream.Write($isi, 0, $isi.Length)
  $p.StandardInput.BaseStream.Flush()
  $p.StandardInput.Close()
  $p.WaitForExit()
  if ($p.ExitCode -ne 0) { Berhenti "Gagal memasang $nama. Baca pesan di atas." }
  Write-Host "  $nama terpasang."
}

$android = Join-Path (Split-Path $PSScriptRoot -Parent) 'android'
$prop = Join-Path $android 'key.properties'
if (-not (Test-Path $prop)) { Berhenti 'key.properties tidak ditemukan di folder android.' }
$isi = [IO.File]::ReadAllText($prop).Trim()
$baris = $isi -split "`r?`n" | Where-Object { $_ -match '^\s*storeFile\s*=' } | Select-Object -Last 1
if (-not $baris) { Berhenti 'Lokasi keystore tidak ada di key.properties.' }
# Di file .properties, garis miring terbalik ditulis dua kali.
$jks = ($baris -replace '^\s*storeFile\s*=\s*', '').Trim().Replace('\\', '\').Replace('\:', ':')
if (-not [IO.Path]::IsPathRooted($jks)) { $jks = Join-Path (Join-Path $android 'app') $jks }
if (-not (Test-Path $jks)) { Berhenti "Keystore tidak ditemukan: $jks" }

$gh = Cari-Gh
if (-not $gh) {
  Write-Host ''
  Write-Host '  Memasang aplikasi resmi GitHub (gh). Setujui kalau Windows bertanya.'
  winget install -e --id GitHub.cli --accept-source-agreements --accept-package-agreements
  $gh = Cari-Gh
  if (-not $gh) { Berhenti 'gh belum terpasang. Pasang dari https://cli.github.com lalu jalankan lagi.' }
}

# Windows PowerShell menganggap pesan error program lain sebagai kegagalan.
$ErrorActionPreference = 'Continue'
& $gh auth status --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) {
  Write-Host ''
  Write-Host '  Masuk ke GitHub: salin kode yang muncul, tekan Enter, lalu tempel di browser.'
  Write-Host '  Kalau ada pertanyaan lain, cukup tekan Enter.'
  Write-Host ''
  & $gh auth login --hostname github.com --git-protocol https --web
  if ($LASTEXITCODE -ne 0) { Berhenti 'Belum berhasil masuk. Jalankan lagi.' }
}
$ErrorActionPreference = 'Stop'

Write-Host ''
$ascii = [Text.Encoding]::ASCII
Kirim-Secret 'KEYSTORE_BASE64' $ascii.GetBytes([Convert]::ToBase64String([IO.File]::ReadAllBytes($jks)))
Kirim-Secret 'KEY_PROPERTIES' (New-Object Text.UTF8Encoding $false).GetBytes($isi)

$ErrorActionPreference = 'Continue'
& $gh workflow run rilis.yml --repo $repo --ref main
if ($LASTEXITCODE -ne 0) { Berhenti 'Kunci sudah terpasang, tapi pembuatan APK belum jalan. Tekan Run workflow di GitHub.' }
Write-Host ''
Write-Host '  SELESAI. APK sedang dibuat di GitHub, sekitar 10-15 menit.'
Write-Host "  Hasilnya nanti ada di https://github.com/$repo/releases"
Write-Host ''
exit 0
