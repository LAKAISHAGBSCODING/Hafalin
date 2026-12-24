import 'models.dart';
import 'text_utils.dart';
import 'word_view.dart';

/// Kata lain di pembelajaran yang sama yang jawabannya persis [input]. Dipakai
/// untuk tahu dua kata yang tertukar. Null kalau tidak ada.
int? confusedWord({
  required String input,
  required WordData target,
  required Iterable<WordData> course,
  required bool answerForeign,
}) {
  final typed = normalizeAnswer(input);
  if (typed.isEmpty) return null;
  // Kata benda tanpa artikelnya juga dikenali.
  bool matches(WordData w) {
    for (final form in acceptedForms(
      answerForeign ? w.foreign : w.indonesian,
    )) {
      if (normalizeAnswer(form) == typed) return true;
      final noun = answerForeign ? splitArticle(form)?.noun : null;
      if (noun != null && normalizeAnswer(noun) == typed) return true;
    }
    return false;
  }

  if (matches(target)) return null;
  for (final w in course) {
    if (w.id != target.id && matches(w)) return w.id;
  }
  return null;
}

/// Satu jawaban percobaan pertama, untuk mencari kata yang sering tertukar.
class ConfusionLog {
  const ConfusionLog(this.wordId, this.result, this.confusedWith);
  final int wordId;
  final AnswerResult result;
  final int? confusedWith;
}

class ConfusedPair {
  const ConfusedPair(this.a, this.b, this.count);
  final int a;
  final int b;
  final int count;
}

/// Dua kata yang tertukar minimal [minCount] kali. Pasangan hilang sendiri
/// setelah kedua katanya dijawab benar [resolveAfter] kali sejak terakhir
/// tertukar.
class ConfusionRule {
  const ConfusionRule();

  static const minCount = 2;
  static const resolveAfter = 2;

  /// [logs] urut dari yang terlama. Hasil urut dari yang paling sering.
  List<ConfusedPair> pairs(Iterable<ConfusionLog> logs) {
    final count = <(int, int), int>{};
    final correct = <(int, int), Map<int, int>>{};
    final byWord = <int, Set<(int, int)>>{};
    for (final l in logs) {
      final other = l.confusedWith;
      if (other != null) {
        final key = l.wordId < other ? (l.wordId, other) : (other, l.wordId);
        count[key] = (count[key] ?? 0) + 1;
        correct[key] = {key.$1: 0, key.$2: 0};
        byWord.putIfAbsent(key.$1, () => {}).add(key);
        byWord.putIfAbsent(key.$2, () => {}).add(key);
        continue;
      }
      if (l.result != AnswerResult.benar) continue;
      for (final key in {...?byWord[l.wordId]}) {
        final done = correct[key]!;
        done[l.wordId] = done[l.wordId]! + 1;
        if (done.values.every((n) => n >= resolveAfter)) {
          count.remove(key);
          correct.remove(key);
          byWord[key.$1]!.remove(key);
          byWord[key.$2]!.remove(key);
        }
      }
    }
    return [
      for (final e in count.entries)
        if (e.value >= minCount) ConfusedPair(e.key.$1, e.key.$2, e.value),
    ]..sort((x, y) => y.count.compareTo(x.count));
  }
}
