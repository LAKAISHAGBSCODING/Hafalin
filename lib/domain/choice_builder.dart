import 'dart:math';

import 'models.dart';
import 'text_utils.dart';
import 'word_view.dart';

class ChoiceQuestion {
  const ChoiceQuestion(this.options, this.correctIndex);
  final List<String> options;
  final int correctIndex;
}

/// Penyusun soal 4 Pilihan: 1 benar, 3 pengecoh dari pembelajaran yang sama.
/// Pengecoh tidak boleh ikut benar.
class ChoiceBuilder {
  const ChoiceBuilder();

  static const optionCount = 4;

  String display(WordData w, Direction d) {
    final alts = splitAlternatives(w.answer(d));
    return alts.isEmpty ? w.answer(d) : alts.first;
  }

  Set<String> _answers(WordData w, Direction d) =>
      splitAlternatives(w.answer(d)).map(normalizeAnswer).toSet();

  Set<String> _meanings(WordData w, Direction d) =>
      splitAlternatives(w.prompt(d)).map(normalizeAnswer).toSet();

  /// Jumlah jawaban berbeda di pembelajaran.
  int distinctAnswers(Iterable<WordData> words, Direction d) =>
      words.map((w) => normalizeAnswer(display(w, d))).toSet().length;

  bool canBuild(Iterable<WordData> words, Direction d) =>
      distinctAnswers(words, d) >= optionCount;

  /// Null kalau pengecoh yang sah kurang dari 3.
  ChoiceQuestion? build(
    WordData target,
    List<WordData> pool,
    Direction d,
    Random random,
  ) {
    final correct = display(target, d);
    final targetAnswers = _answers(target, d);
    final targetMeanings = _meanings(target, d);
    final used = <String>{normalizeAnswer(correct)};

    final candidates = [...pool]..shuffle(random);
    final distractors = <String>[];
    for (final w in candidates) {
      if (distractors.length == optionCount - 1) break;
      if (w.id == target.id) continue;
      final text = display(w, d);
      final norm = normalizeAnswer(text);
      if (used.contains(norm)) continue;
      // Pengecoh yang juga jawaban sah untuk soal ini dilewati.
      if (_answers(w, d).intersection(targetAnswers).isNotEmpty) continue;
      if (_meanings(w, d).intersection(targetMeanings).isNotEmpty) continue;
      used.add(norm);
      distractors.add(text);
    }
    if (distractors.length < optionCount - 1) return null;

    final options = [correct, ...distractors]..shuffle(random);
    return ChoiceQuestion(options, options.indexOf(correct));
  }
}

/// Kata benda dengan artikel (untuk latihan der/die/das).
class ArticleRule {
  const ArticleRule();

  static const minNouns = 5;
  static const articles = ['der', 'die', 'das'];

  ({String article, String noun})? of(WordData w) => articleOfField(w.foreign);

  List<WordData> nouns(Iterable<WordData> words) =>
      words.where((w) => of(w) != null).toList();
}
