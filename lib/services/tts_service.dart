import 'package:flutter_tts/flutter_tts.dart';

import '../domain/language.dart';

/// Suara (text-to-speech) offline dari HP.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  final Map<String, bool> _available = {};
  String? _currentLocale;

  static const normalRate = 0.45;
  static const slowRate = 0.2;

  /// Apakah suara untuk bahasa ini ada di HP.
  Future<bool> isAvailable(Language lang) async {
    final locale = lang.ttsLocale;
    if (locale == null) return false;
    final cached = _available[locale];
    if (cached != null) return cached;
    bool ok;
    try {
      final r = await _tts.isLanguageAvailable(locale);
      ok = r == true || r == 1;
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

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
