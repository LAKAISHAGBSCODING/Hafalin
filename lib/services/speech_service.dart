import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:speech_to_text/speech_to_text.dart';

import '../core/device.dart';
import '../domain/language.dart';

enum SpeechProblem { unsupported, permission, nothing, language, network, busy }

class SpeechException implements Exception {
  const SpeechException(this.problem);
  final SpeechProblem problem;
}

/// Pengenal suara bawaan perangkat. Suaranya tidak direkam atau disimpan oleh
/// Hafalin, tapi perangkat bisa memprosesnya lewat internet.
class SpeechService {
  final _stt = SpeechToText();
  Completer<List<String>>? _waiting;

  /// Aplikasi Windows hanya mengenali bahasa Windows, jadi tidak dipakai.
  static bool get supported => !isLaptop;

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

  static SpeechProblem _problem(String error) {
    final e = error.toLowerCase();
    bool has(List<String> parts) => parts.any(e.contains);
    if (has(['permission', 'not-allowed', 'audio-capture'])) {
      return SpeechProblem.permission;
    }
    if (has(['language'])) return SpeechProblem.language;
    if (has(['network', 'server'])) return SpeechProblem.network;
    if (has(['not supported', 'not_supported', 'service-not-allowed'])) {
      return SpeechProblem.unsupported;
    }
    if (has(['busy', 'client', 'too_many'])) return SpeechProblem.busy;
    return SpeechProblem.nothing;
  }

  Future<void> _prepare() async {
    if (!supported) throw const SpeechException(SpeechProblem.unsupported);
    bool ok;
    try {
      ok = await _stt.initialize(
        onError: (e) => _fail(_problem(e.errorMsg)),
        onStatus: (s) {
          if (s != SpeechToText.doneStatus) return;
          // Hasil akhir bisa datang sedikit setelah selesai mendengar.
          final waiting = _waiting;
          Timer(const Duration(milliseconds: 1500), () {
            if (waiting != null && _waiting == waiting) {
              _fail(SpeechProblem.nothing);
            }
          });
        },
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

  /// Dengarkan satu ucapan. [sentence] memberi waktu lebih lama. Hasilnya beberapa kemungkinan teks, yang paling
  /// diyakini lebih dulu.
  Future<List<String>> listen(
    Language lang, {
    bool sentence = false,
    void Function(String text)? onPartial,
  }) async {
    final locale = lang.ttsLocale;
    if (locale == null) throw const SpeechException(SpeechProblem.language);
    await cancel();
    await _prepare();
    final done = _waiting = Completer<List<String>>();
    try {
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
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenFor: Duration(seconds: sentence ? 25 : 10),
          pauseFor: const Duration(seconds: 3),
          cancelOnError: true,
        ),
      );
    } catch (_) {
      _fail(SpeechProblem.busy);
    }
    return done.future.timeout(
      Duration(seconds: sentence ? 31 : 16),
      onTimeout: () {
        cancel();
        throw const SpeechException(SpeechProblem.nothing);
      },
    );
  }

  /// Selesai bicara: nilai yang sudah terdengar.
  Future<void> stop() async {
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
