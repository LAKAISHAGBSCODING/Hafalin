import 'package:flutter/foundation.dart';

import '../domain/sync_link.dart';

/// Aplikasi laptop (bukan web yang dibuka di laptop).
bool get isLaptop =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux => true,
      _ => false,
    };

/// Biasanya punya keyboard, jadi tombol pintas dinyalakan.
bool get hasKeyboard =>
    isLaptop ||
    kIsWeb &&
        switch (defaultTargetPlatform) {
          TargetPlatform.android || TargetPlatform.iOS => false,
          _ => true,
        };

String get deviceName => isLaptop
    ? 'laptop ini'
    : kIsWeb
    ? 'browser ini'
    : 'HP ini';

/// Pesan kalau suara sebuah bahasa belum terpasang.
String missingVoice(String language) =>
    'Suara bahasa $language belum ada di $deviceName. '
    '${isLaptop
        ? 'Pasang lewat Setelan Windows > Waktu & bahasa > Ucapan.'
        : kIsWeb
        ? 'Pasang lewat setelan perangkat atau pakai browser lain.'
        : 'Pasang lewat Setelan HP > Text-to-speech.'}';

/// Tautan sambungan dari alamat web yang dibuka lewat QR. Dibaca sekali saat
/// aplikasi dimuat, sebelum alamatnya diganti oleh navigasi.
final SyncLink? launchLink = kIsWeb
    ? SyncLink.parse('${Uri.base.origin}/#${Uri.base.fragment}')
    : null;
