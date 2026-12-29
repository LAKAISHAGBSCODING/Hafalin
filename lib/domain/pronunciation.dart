/// Penilaian pelafalan (bagian 5F). Pengenal suara mengubah ucapan jadi teks,
/// lalu teksnya dicocokkan dengan kata yang diminta. Yang dinilai adalah
/// seberapa jelas katanya dikenali, bukan bunyi huruf satu per satu.
library;

import 'dart:math';

import 'language.dart';
import 'text_utils.dart';

enum PronunciationGrade { good, close, poor }

class PronunciationScore {
  const PronunciationScore({
    required this.percent,
    required this.parts,
    required this.heard,
  });

  /// 0 sampai 100.
  final int percent;

  /// Nilai tiap kata dari jawaban yang paling cocok.
  final List<({String text, int percent})> parts;

  /// Yang ditangkap pengenal suara.
  final String heard;

  PronunciationGrade get grade => gradeOf(percent);

  static PronunciationGrade gradeOf(int percent) => percent >= 90
      ? PronunciationGrade.good
      : percent >= 70
      ? PronunciationGrade.close
      : PronunciationGrade.poor;
}

final _marks = RegExp(r'[^\p{L}\p{N}\p{M}\s]', unicode: true);
final _digits = RegExp(r'\d+');

String _clean(String text, Language lang) {
  // Tanda hubung dan apostrof tidak terdengar.
  var t = normalizeAnswer(text.replaceAll(_marks, ' '));
  if (lang.isGerman) {
    t = foldGerman(
      t.replaceAllMapped(
        _digits,
        (m) => germanNumber(int.parse(m[0]!)) ?? m[0]!,
      ),
    );
  }
  return t;
}

/// Pengenal suara menulis "zwei" sebagai "2". Null di atas 100.
String? germanNumber(int n) {
  const small = [
    'null', 'eins', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben', //
    'acht', 'neun', 'zehn', 'elf', 'zwölf', 'dreizehn', 'vierzehn',
    'fünfzehn', 'sechzehn', 'siebzehn', 'achtzehn', 'neunzehn',
  ];
  const tens = [
    '', '', 'zwanzig', 'dreißig', 'vierzig', 'fünfzig', 'sechzig', //
    'siebzig', 'achtzig', 'neunzig',
  ];
  if (n < 0 || n > 100) return null;
  if (n == 100) return 'hundert';
  if (n < 20) return small[n];
  final one = n % 10;
  if (one == 0) return tens[n ~/ 10];
  return '${one == 1 ? 'ein' : small[one]}und${tens[n ~/ 10]}';
}

/// 1 kalau sama persis, 0 kalau sama sekali berbeda.
double similarity(String a, String b) {
  if (a == b) return 1;
  final x = a.runes.toList();
  final y = b.runes.toList();
  if (x.isEmpty || y.isEmpty) return 0;
  var row = [for (var j = 0; j <= y.length; j++) j];
  for (var i = 1; i <= x.length; i++) {
    final next = [i];
    for (var j = 1; j <= y.length; j++) {
      next.add(
        [
          next[j - 1] + 1,
          row[j] + 1,
          row[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1),
        ].reduce(min),
      );
    }
    row = next;
  }
  return 1 - row.last / max(x.length, y.length);
}

/// Nilai terbaik dari semua kemungkinan yang ditangkap. [heard] diurutkan
/// dari yang paling diyakini pengenal suara; tebakan berikutnya dinilai lebih
/// rendah. Null kalau tidak ada yang terdengar.
///
/// [sentence]: titik koma dan garis miring di kalimat bukan pemisah jawaban.
PronunciationScore? scorePronunciation(
  String text,
  List<String> heard,
  Language lang, {
  String reading = '',
  bool sentence = false,
}) {
  final asian = const {'ja', 'zh', 'ko'}.contains(lang.code);
  final targets = [
    if (sentence)
      withoutParens(text)
    else
      for (final a in splitAlternatives(text)) withoutParens(a),
    // Pengenal suara bisa menulis kana padahal katanya kanji.
    if (asian && reading.isNotEmpty) withoutParens(reading),
  ];
  ({double score, String target, List<String> words, String heard})? best;
  for (final (rank, guess) in heard.indexed) {
    final said = _clean(guess, lang);
    if (said.isEmpty) continue;
    final words = said.split(' ');
    final trust = 1 - 0.07 * min(rank, 3);
    for (final target in targets) {
      final want = _clean(target, lang).replaceAll(' ', '');
      if (want.isEmpty) continue;
      // Kata yang diulang atau gumaman di sekitarnya tidak mengurangi nilai.
      for (var from = 0; from < words.length; from++) {
        for (var to = from + 1; to <= words.length; to++) {
          final part = words.sublist(from, to);
          final score = similarity(want, part.join()) * trust;
          if (best == null || score > best.score) {
            best = (score: score, target: target, words: part, heard: guess);
          }
        }
      }
    }
  }
  if (best == null) return null;
  final b = best;
  final whole = (b.score * 100).round();
  final joined = b.words.join();
  return PronunciationScore(
    percent: whole,
    heard: b.heard.trim(),
    parts: [
      for (final p in b.target.split(RegExp(r'\s+')))
        if (_clean(p, lang) case final String want when want.isNotEmpty)
          (
            text: p,
            // Kata majemuk kadang ditulis terpisah oleh pengenal suara.
            percent: joined.contains(want.replaceAll(' ', '')) &&
                    want.length > 3
                ? 100
                : ([
                        0.0,
                        for (final w in b.words)
                          similarity(want.replaceAll(' ', ''), w),
                      ].reduce(max) *
                      100)
                  .round(),
          ),
    ],
  );
}
