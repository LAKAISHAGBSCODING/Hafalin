import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';

import '../core/device.dart';
import '../domain/language.dart';

/// Suara (text-to-speech) offline dari HP.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  final Map<String, bool> _available = {};
  String? _currentLocale;

  /// Selesai saat suara yang ditunggu habis atau dihentikan.
  Completer<void>? _waiting;

  void _finishWaiting() {
    final w = _waiting;
    _waiting = null;
    if (w != null && !w.isCompleted) w.complete();
  }

  /// Skala kecepatan di web berbeda: 1 berarti normal.
  static const normalRate = kIsWeb ? 0.9 : 0.45;
  static const slowRate = kIsWeb ? 0.55 : 0.2;

  /// Apakah suara untuk bahasa ini ada di HP.
  Future<bool> isAvailable(Language lang) async {
    final locale = lang.ttsLocale;
    if (locale == null) return false;
    final cached = _available[locale];
    if (cached != null) return cached;
    bool ok;
    try {
      if (isLaptop) {
        // Di Windows hanya ada daftar suara yang terpasang.
        final all = await _tts.getLanguages as List?;
        ok = all?.contains(locale) ?? false;
      } else {
        final r = await _tts.isLanguageAvailable(locale);
        ok = r == true || r == 1;
      }
    } catch (_) {
      ok = false;
    }
    // Hanya hasil "ada" yang diingat: suara bisa dipasang selagi aplikasi
    // terbuka.
    if (ok) _available[locale] = true;
    return ok;
  }

  /// Putar teks. Mengembalikan false kalau suara tidak tersedia.
  Future<bool> speak(String text, Language lang, {bool slow = false}) async {
    if (!await isAvailable(lang)) return false;
    try {
      if (_currentLocale != lang.ttsLocale) {
        await _tts.setLanguage(lang.ttsLocale!);
        _currentLocale = lang.ttsLocale;
      }
      await _tts.setSpeechRate(slow ? slowRate : normalRate);
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Putar teks dan tunggu sampai selesai dibacakan.
  Future<bool> speakAndWait(String text, Language lang) async {
    _finishWaiting();
    final done = _waiting = Completer<void>();
    // Kejadian "dibatalkan" sengaja tidak dipakai: bisa datang terlambat dari
    // suara sebelumnya. stop() sudah menyelesaikan penantian sendiri.
    _tts.setCompletionHandler(_finishWaiting);
    _tts.setErrorHandler((_) => _finishWaiting());
    if (!await speak(text, lang)) return false;
    // Batas waktu supaya tidak macet kalau HP tidak memberi kabar selesai.
    await done.future.timeout(
      Duration(seconds: 5, milliseconds: text.length * 200),
      onTimeout: () {},
    );
    return true;
  }

  Future<void> stop() async {
    _finishWaiting();
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
