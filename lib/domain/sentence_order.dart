import 'dart:math';

import 'word_view.dart';

/// Contoh kalimat yang dipecah per kata untuk Susun Kalimat.
class SentenceOrder {
  const SentenceOrder(this.tokens, this.ending);

  /// Kata dalam urutan yang benar.
  final List<String> tokens;

  /// Tanda baca penutup, ditampilkan tetap di akhir.
  final String ending;

  /// Benar kalau tulisannya sama. Kata yang muncul dua kali boleh tertukar.
  bool isCorrect(List<String> chosen) => wrongAt(chosen).isEmpty;

  /// Posisi yang tidak sesuai.
  Set<int> wrongAt(List<String> chosen) => {
    for (var i = 0; i < tokens.length; i++)
      if (i >= chosen.length || chosen[i] != tokens[i]) i,
  };

  /// Urutan acak yang pasti berbeda dari kalimat aslinya.
  List<String> scrambled(Random rng) {
    final out = [...tokens];
    do {
      out.shuffle(rng);
    } while (isCorrect(out));
    return out;
  }
}

// Bahasa tanpa spasi antar kata tidak bisa dipecah.
final _noSpaces = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}'
  r'\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}]',
  unicode: true,
);
final _ending = RegExp(r'[.!?…؟。]+$');

/// Null kalau kalimatnya kosong, kurang dari 3 kata, atau terlalu panjang
/// untuk disusun di layar HP.
SentenceOrder? sentenceOrder(WordData word) {
  final sentence = word.example.trim();
  if (sentence.isEmpty || _noSpaces.hasMatch(sentence)) return null;
  final ending = _ending.firstMatch(sentence)?.group(0) ?? '';
  final tokens = sentence
      .substring(0, sentence.length - ending.length)
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (tokens.length < 3 || tokens.length > 14) return null;
  if (tokens.toSet().length < 2) return null;
  return SentenceOrder(tokens, ending);
}
