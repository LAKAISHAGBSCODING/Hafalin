#!/usr/bin/env bash
# Tampilkan bagian penting dari log sebagai catatan di halaman Actions.
# Pakai: catat-gagal.sh <judul> <log> <pola>
set -euo pipefail
isi=$(grep -nE -A14 "$3" "$2" | head -c 9000 || true)
[ -n "$isi" ] || isi=$(tail -n 50 "$2" | tail -c 9000)
isi=${isi//'%'/'%25'}
isi=${isi//$'\r'/}
isi=${isi//$'\n'/'%0A'}
for ((i = 0; i < ${#isi}; i += 3000)); do
  echo "::error title=$1 $((i / 3000 + 1))::${isi:i:3000}"
done
