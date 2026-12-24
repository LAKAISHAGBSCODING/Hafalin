import 'package:audioplayers/audioplayers.dart';

/// Efek suara pendek untuk jawaban benar dan salah.
class SoundService {
  // Dibuat saat pertama dipakai, supaya layar yang tidak memakai suara
  // tidak menyalakan pemutar.
  late final AudioPlayer _correct = AudioPlayer(playerId: 'sfx_benar');
  late final AudioPlayer _wrong = AudioPlayer(playerId: 'sfx_salah');
  bool _ready = false;

  Future<void> _prepare() async {
    if (_ready) return;
    _ready = true;
    // Efek suara tidak boleh menghentikan musik atau suara lain di HP.
    final ctx = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
        .build();
    for (final p in [_correct, _wrong]) {
      await p.setAudioContext(ctx);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setPlayerMode(PlayerMode.lowLatency);
    }
    await _correct.setSource(AssetSource('sounds/benar.wav'));
    await _wrong.setSource(AssetSource('sounds/salah.wav'));
  }

  Future<void> play({required bool correct}) async {
    try {
      await _prepare();
      final p = correct ? _correct : _wrong;
      await p.stop();
      await p.resume();
    } catch (_) {
      // Suara efek bersifat tambahan; kegagalan tidak boleh mengganggu sesi.
    }
  }
}
