import 'dart:async';

import '../data/database.dart';
import 'browser_none.dart' if (dart.library.js_interop) 'browser_web.dart';

/// Hal yang hanya ada di versi web. Di HP dan laptop tidak melakukan apa pun.
abstract class Browser {
  const Browser();
  bool get iPhone => false;

  /// Dibuka dari ikon Layar Utama, bukan dari tab browser.
  bool get installed => false;
  bool get disconnected => false;
  void markDisconnected(bool value) {}

  /// Muat ulang halaman, lalu sambungkan [pending]. False kalau tidak bisa.
  bool reload(String pending) => false;
  String takePending() => '';

  /// Taruh tautan di alamat halaman supaya terbawa ke Layar Utama.
  void carryLink(String? link) {}
}

/// Diganti di tes.
Browser browser = createBrowser();

/// iPhone bisa memutus penyimpanan browser saat Hafalin ditinggalkan, dan
/// hanya pulih kalau halamannya dimuat ulang. True kalau sedang dimuat ulang.
Future<bool> reopenIfClosed(AppDatabase db, {Object? pending}) async {
  try {
    await db
        .customSelect('SELECT 1')
        .get()
        .timeout(const Duration(seconds: 15));
    return false;
  } catch (_) {
    return browser.reload(pending == null ? '' : '$pending');
  }
}
