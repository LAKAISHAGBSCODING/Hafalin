import 'package:flutter/services.dart';

/// Menahan layar tetap menyala, dipakai selama Dengarkan Otomatis berjalan.
class ScreenService {
  static const _channel = MethodChannel('hafalin/layar');

  Future<void> keepOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('tetapMenyala', on);
    } catch (_) {
      // Tidak ada di perangkat ini: layar mati seperti biasa.
    }
  }
}
