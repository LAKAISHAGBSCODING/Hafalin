import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/device.dart';
import '../domain/language.dart';

enum SpeechProblem {
  unsupported,
  permission,
  nothing,

  /// Tombolnya dilepas sebelum mikrofon menyala.
  tooShort,
  language,
  network,
  busy,
}

class SpeechException implements Exception {
  const SpeechException(this.problem);
  final SpeechProblem problem;
}

/// Pengenal suara bawaan perangkat. Suaranya tidak direkam atau disimpan oleh
/// Hafalin, tapi perangkat bisa memprosesnya lewat internet.
class SpeechService {
  final _stt = SpeechToText();
  Completer<List<String>>? _waiting;
  VoidCallback? _onReady;

  /// Mikrofon sudah menyala untuk ucapan yang sedang ditunggu.
  bool _started = false;

  /// Aplikasi Windows hanya mengenali bahasa Windows, jadi tidak dipakai.
  static bool get supported => !isLaptop;

  /// Browser tidak memberi tahu keras suaranya.
  static bool get hasLevel => !kIsWeb;

  /// Keras suara 0 sampai 1. Skala aslinya berbeda di tiap sistem.
  static double loudness(double raw) => switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => (raw + 50) / 50,
    _ => (raw + 2) / 12,
  }.clamp(0.0, 1.0);

  void _finish(List<String> heard) {
    final w = _waiting;
    _waiting = null;
    if (w != null && !w.isCompleted) w.complete(heard);
  }

  void _fail(SpeechProblem problem) {
    final w = _waiting;
    _waiting = null;
    if (w != null && !w.isCompleted) w.completeError(SpeechException(problem));
  }

  void _ready() {
    if (_started || _waiting == null) return;
    _started = true;
    _onReady?.call();
  }

  static SpeechProblem _problem(String error) {
    final e = error.toLowerCase();
    bool has(List<String> parts) => parts.any(e.contains);
    // Diperiksa dulu karena juga berisi kata not-allowed.
    if (has(['service-not-allowed'])) return SpeechProblem.unsupported;
    if (has(['permission', 'not-allowed', 'audio-capture'])) {
      return SpeechProblem.permission;
    }
    if (has(['language'])) return SpeechProblem.language;
    if (has(['network', 'server'])) return SpeechProblem.network;
    if (has(['not supported', 'not_supported'])) {
      return SpeechProblem.unsupported;
    }
    if (has(['busy', 'client', 'too_many'])) return SpeechProblem.busy;
    return SpeechProblem.nothing;
  }

  void _onStatus(String status) {
    if (status == SpeechToText.listeningStatus) _ready();
    if (status != SpeechToText.doneStatus) return;
    // Hasil akhir bisa datang sedikit setelah selesai mendengar.
    final waiting = _waiting;
    Timer(const Duration(milliseconds: 2500), () {
      if (waiting != null && _waiting == waiting) _fail(SpeechProblem.nothing);
    });
  }

  Future<void> _prepare() async {
    if (!supported) throw const SpeechException(SpeechProblem.unsupported);
    bool ok;
    try {
      ok = await _stt.initialize(
        onError: (e) => _fail(_problem(e.errorMsg)),
        onStatus: _onStatus,
      );
    } catch (_) {
      ok = false;
    }
    if (ok) return;
    final allowed = kIsWeb || await _stt.hasPermission;
    throw SpeechException(
      allowed ? SpeechProblem.unsupported : SpeechProblem.permission,
    );
  }

  /// Dengarkan satu ucapan sampai [stop]. Hasilnya beberapa kemungkinan teks,
  /// yang paling diyakini lebih dulu.
  ///
  /// [onReady] dipanggil saat mikrofon benar-benar menyala, dan [onLevel]
  /// berisi keras suara 0 sampai 1.
  Future<List<String>> listen(
    Language lang, {
    void Function(String text)? onPartial,
    VoidCallback? onReady,
    ValueChanged<double>? onLevel,
  }) async {
    final locale = lang.ttsLocale;
    if (locale == null) throw const SpeechException(SpeechProblem.language);
    await cancel();
    final done = _waiting = Completer<List<String>>();
    // Bisa gagal sebelum ada yang menunggu hasilnya.
    done.future.ignore();
    _started = false;
    _onReady = onReady;
    try {
      await _prepare();
      // Tombolnya sudah dilepas selagi menyiapkan mikrofon.
      if (_waiting != done) return await done.future;
      await _stt.listen(
        onResult: (r) {
          if (_waiting != done) return;
          if (!r.finalResult) {
            onPartial?.call(r.recognizedWords);
            return;
          }
          final heard = [
            for (final a in r.alternates)
              if (a.recognizedWords.trim().isNotEmpty) a.recognizedWords,
          ];
          heard.isEmpty ? _fail(SpeechProblem.nothing) : _finish(heard);
        },
        onSoundLevelChange: (v) {
          if (_waiting == done) onLevel?.call(loudness(v));
        },
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenFor: const Duration(seconds: 30),
          // Yang menentukan selesai adalah tombolnya, bukan jeda.
          pauseFor: const Duration(seconds: 10),
          cancelOnError: true,
        ),
      );
      if (_waiting == done) {
        _ready();
      } else {
        await _stt.cancel();
      }
    } on SpeechException catch (e) {
      if (_waiting == done) _fail(e.problem);
    } catch (_) {
      if (_waiting == done) _fail(SpeechProblem.busy);
    }
    return done.future.timeout(
      const Duration(seconds: 36),
      onTimeout: () {
        cancel();
        throw const SpeechException(SpeechProblem.nothing);
      },
    );
  }

  /// Selesai bicara: nilai yang sudah terdengar.
  Future<void> stop() async {
    if (_waiting == null) return;
    if (!_started) {
      _fail(SpeechProblem.tooShort);
      return;
    }
    try {
      await _stt.stop();
    } catch (_) {}
  }

  Future<void> cancel() async {
    if (_waiting == null) return;
    _fail(SpeechProblem.nothing);
    try {
      await _stt.cancel();
    } catch (_) {}
  }
}
