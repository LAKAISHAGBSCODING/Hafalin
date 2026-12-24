import 'text_utils.dart';
import 'word_view.dart';

/// Contoh kalimat yang salah satu katanya dikosongkan.
class SentenceGap {
  const SentenceGap({
    required this.parts,
    required this.answer,
    required this.expectedField,
    required this.otherForms,
  });

  /// Potongan kalimat di antara bagian yang kosong.
  final List<String> parts;

  /// Kata yang dikosongkan, persis seperti di kalimat.
  final String answer;

  /// Isian yang diterima: kata itu, dengan atau tanpa artikelnya.
  final String expectedField;

  /// Bentuk lain dari kata yang sama, yang tidak ada di kalimat ini.
  final List<String> otherForms;

  static const blank = '_____';

  String get question => parts.join(blank);
}

// Bahasa yang ditulis tanpa spasi atau menempelkan partikel: Jepang,
// Mandarin, dan Korea. Batas kata tidak bisa dipakai di sana.
final _noWordBoundary = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]',
  unicode: true,
);

/// Cari kata di contoh kalimatnya lalu kosongkan. Null kalau kalimatnya kosong
/// atau katanya tidak ada di situ dengan bentuk yang sama.
SentenceGap? sentenceGap(WordData word) {
  final sentence = word.example.trim();
  if (sentence.isEmpty) return null;
  final alts = splitAlternatives(word.foreign).map(withoutParens).toList();
  for (final alt in alts) {
    final noun = splitArticle(alt)?.noun;
    final target = noun ?? alt;
    if (target.isEmpty) continue;
    final escaped = RegExp.escape(target);
    final pattern = RegExp(
      _noWordBoundary.hasMatch(target)
          ? escaped
          : '(?<![\\p{L}\\p{M}\\p{N}])$escaped(?![\\p{L}\\p{M}\\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
    final match = pattern.firstMatch(sentence);
    if (match == null) continue;
    final parts = sentence.split(pattern);
    // Kalimat yang isinya hanya kata itu tidak memberi petunjuk apa pun.
    if (!parts.any((p) => normalizeAnswer(p).isNotEmpty)) continue;
    return SentenceGap(
      parts: parts,
      answer: match.group(0)!,
      expectedField: noun == null ? target : '$noun; $alt',
      otherForms: [
        for (final other in alts)
          if (other != alt) ...[other, ?splitArticle(other)?.noun],
      ],
    );
  }
  return null;
}
