import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Efek suara pendek untuk jawaban benar dan salah.
///
/// Memakai kumpulan pemutar yang sudah disiapkan sejak awal sesi
/// ([warmUp]), supaya bunyi keluar tepat saat menjawab, bukan terlambat
/// karena file baru dimuat.
class SoundService {
  Future<(AudioPool, AudioPool)>? _pools;

  Future<(AudioPool, AudioPool)> _load() {
    return _pools ??= () async {
      // Tidak menghentikan musik atau suara lain di HP.
      final ctx = AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build();
      final correct = await AudioPool.create(
        source: AssetSource('sounds/benar.wav'),
        maxPlayers: 2,
        audioContext: ctx,
      );
      final wrong = await AudioPool.create(
        source: AssetSource('sounds/salah.wav'),
        maxPlayers: 2,
        audioContext: ctx,
      );
      return (correct, wrong);
    }();
  }

  /// Siapkan suara lebih awal (dipanggil saat sesi dibuka).
  void warmUp() => unawaited(_load().then((_) {}, onError: (_) {}));

  Future<void> play({required bool correct}) async {
    try {
      final (ok, miss) = await _load();
      await (correct ? ok : miss).start(volume: 1.0);
    } catch (_) {
      // Suara efek bersifat tambahan; kegagalan tidak boleh mengganggu sesi.
      _pools = null;
    }
  }
}
