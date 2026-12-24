import 'dart:math';

import 'text_utils.dart';
import 'word_view.dart';

/// Pasangan sekali tampil dan kata paling banyak sekali main.
const matchRoundSize = 5;
const matchMaxWords = 30;

/// Kurang dari ini permainannya sudah ketebak.
const matchMinPairs = 3;

bool _clash(WordData a, WordData b) {
  Set<String> of(String field) =>
      splitAlternatives(field).map(normalizeAnswer).toSet();
  return of(a.foreign).intersection(of(b.foreign)).isNotEmpty ||
      of(a.indonesian).intersection(of(b.indonesian)).isNotEmpty;
}

/// Bagi kata menjadi beberapa ronde. Dalam satu ronde tidak ada dua kata
/// dengan arti atau jawaban yang sama, supaya setiap kartu punya tepat satu
/// pasangan. Ronde terakhir yang kurang diisi kata dari ronde lain.
List<List<WordData>> buildMatchRounds(List<WordData> words, Random rng) {
  final pool = [...words]..shuffle(rng);
  final rounds = <List<WordData>>[];
  for (final w in pool.take(matchMaxWords)) {
    final room = rounds
        .where((r) => r.length < matchRoundSize && !r.any((o) => _clash(o, w)))
        .firstOrNull;
    room == null ? rounds.add([w]) : room.add(w);
  }
  for (final round in rounds) {
    for (final w in pool) {
      if (round.length >= matchMinPairs) break;
      if (!round.any((o) => o.id == w.id || _clash(o, w))) round.add(w);
    }
  }
  return [
    for (final r in rounds)
      if (r.length >= matchMinPairs) r,
  ];
}
