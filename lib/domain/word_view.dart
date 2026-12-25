import 'models.dart';
import 'text_utils.dart';

/// Data kata yang dibutuhkan aturan (tanpa ketergantungan ke database).
class WordData {
  const WordData({
    required this.id,
    required this.indonesian,
    required this.foreign,
    this.reading = '',
    this.example = '',
    this.exampleMeaning = '',
    this.mnemonic = '',
    this.note = '',
    this.category = '',
  });

  final int id;
  final String indonesian;
  final String foreign;
  final String reading;
  final String example;
  final String exampleMeaning;
  final String mnemonic;
  final String note;
  final String category;

  /// Teks soal sesuai arah.
  String prompt(Direction d) =>
      d == Direction.idToForeign ? indonesian : foreign;

  /// Isian jawaban sesuai arah.
  String answer(Direction d) =>
      d == Direction.idToForeign ? foreign : indonesian;
}

/// Jawaban dari kata lain di pembelajaran yang sama dengan arti yang sama
/// (aturan 8.4).
List<String> otherAcceptableAnswers(
  WordData target,
  Iterable<WordData> course,
  Direction d,
) {
  Set<String> meanings(WordData w) =>
      splitAlternatives(d == Direction.idToForeign ? w.indonesian : w.foreign)
          .map(normalizeAnswer)
          .toSet();

  final targetMeanings = meanings(target);
  final targetAnswers = splitAlternatives(target.answer(d))
      .map(normalizeAnswer)
      .toSet();
  final out = <String>[];
  for (final w in course) {
    if (w.id == target.id) continue;
    if (meanings(w).intersection(targetMeanings).isEmpty) continue;
    for (final alt in splitAlternatives(w.answer(d))) {
      if (!targetAnswers.contains(normalizeAnswer(alt))) out.add(alt);
    }
  }
  return out;
}
