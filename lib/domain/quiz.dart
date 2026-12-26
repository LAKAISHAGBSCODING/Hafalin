import 'dart:math';

import 'conversation.dart';
import 'grammar.dart';
import 'text_utils.dart';

/// Satu soal pilihan yang siap ditampilkan.
class QuizItem {
  const QuizItem({
    required this.source,
    required this.instruction,
    required this.question,
    required this.options,
    required this.correct,
    this.before,
    this.hint = '',
    this.reason = '',
    this.sentence = '',
    this.meaning = '',
    this.questionForeign = true,
    this.optionsForeign = true,
  });

  /// Judul materi atau percakapan asalnya.
  final String source;
  final String instruction;

  /// Kalimat percakapan sebelum soal ini.
  final ConversationLine? before;

  /// Boleh memuat [questionBlank]. Kosong untuk soal memilih balasan.
  final String question;

  /// Arti kalimat, supaya hanya satu pilihan yang cocok.
  final String hint;
  final List<String> options;
  final int correct;
  final String reason;

  /// Kalimat asing yang utuh, untuk dibacakan setelah menjawab.
  final String sentence;
  final String meaning;
  final bool questionForeign;
  final bool optionsForeign;

  String get answer => options[correct];
}

/// Soal dari materi grammar, diacak.
List<QuizItem> grammarQuiz(
  Iterable<GrammarDraft> topics,
  Random rng, {
  int max = 10,
}) {
  final out = [
    for (final d in topics)
      for (final q in d.questions) _fromGrammar(d.title, q, rng),
  ]..shuffle(rng);
  return out.take(max).toList();
}

QuizItem _fromGrammar(String title, GrammarQuestion q, Random rng) {
  final options = [...q.options]..shuffle(rng);
  return QuizItem(
    source: title,
    instruction: q.hasBlank ? 'Isi bagian yang kosong' : 'Pilih jawabannya',
    question: q.question,
    questionForeign: q.hasBlank,
    options: options,
    correct: options.indexOf(q.answer),
    reason: q.reason,
    sentence: q.hasBlank ? q.question.replaceAll(questionBlank, q.answer) : '',
  );
}

final _word = RegExp(r"[\p{L}\p{M}\p{N}'’-]+", unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _noSpaces = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}]',
  unicode: true,
);

/// Soal dari satu percakapan, mengikuti urutan kalimatnya. Dibuat langsung
/// dari isinya, jadi percakapan yang ditulis sendiri juga punya soal.
List<QuizItem> conversationQuiz(
  ConversationDraft d,
  Random rng, {
  int max = 12,
}) {
  final out = <QuizItem>[];
  var turn = rng.nextInt(3);
  for (var i = 0; i < d.lines.length; i++) {
    final kinds = [_blank, _reply, _meaning];
    // Jenis soal bergantian. Kalau tidak cocok untuk kalimat ini, pakai yang
    // berikutnya.
    for (var k = 0; k < kinds.length; k++) {
      final item = kinds[(turn + k) % kinds.length](d, i, rng);
      if (item == null) continue;
      out.add(item);
      turn += k + 1;
      break;
    }
  }
  while (out.length > max) {
    out.removeAt(rng.nextInt(out.length));
  }
  return out;
}

/// Soal campuran dari beberapa percakapan.
List<QuizItem> mixedConversationQuiz(
  Iterable<ConversationDraft> all,
  Random rng, {
  int max = 10,
}) {
  final out = [for (final d in all) ...conversationQuiz(d, rng)]..shuffle(rng);
  return out.take(max).toList();
}

ConversationLine? _before(ConversationDraft d, int i) =>
    i == 0 ? null : d.lines[i - 1];

/// Pilihan jawaban dengan paling banyak 3 pengecoh. Null kalau pengecohnya
/// kurang dari 2.
({List<String> options, int correct})? _options(
  String answer,
  Iterable<String> others,
  Random rng,
) {
  final seen = {normalizeAnswer(answer)};
  final wrong = <String>[];
  for (final o in others) {
    if (o.trim().isNotEmpty && seen.add(normalizeAnswer(o))) wrong.add(o);
    if (wrong.length == 3) break;
  }
  if (wrong.length < 2) return null;
  final options = [answer, ...wrong]..shuffle(rng);
  return (options: options, correct: options.indexOf(answer));
}

/// Kosongkan satu kata: yang ditebalkan kalau ada, atau kata lain yang cukup
/// panjang.
QuizItem? _blank(ConversationDraft d, int i, Random rng) {
  final line = d.lines[i];
  final full = plainText(line.sentence);
  final parts = boldParts(line.sentence);
  final bold = [
    for (final (n, p) in parts.indexed)
      if (p.$2) n,
  ];
  final others = [
    for (final (n, l) in d.lines.indexed)
      if (n != i) l,
  ]..shuffle(rng);
  final inLine = {for (final m in _word.allMatches(full)) m[0]!.toLowerCase()};
  final pool = [
    if (bold.isNotEmpty)
      for (final l in others)
        for (final (text, marked) in boldParts(l.sentence))
          if (marked) text,
    ...([
      for (final l in others)
        if (!_noSpaces.hasMatch(l.sentence))
          for (final m in _word.allMatches(plainText(l.sentence)))
            if (m[0]!.length >= 3 && !inLine.contains(m[0]!.toLowerCase()))
              m[0]!,
    ]..shuffle(rng)),
  ];

  final String answer;
  final String question;
  if (bold.isNotEmpty) {
    final at = bold[rng.nextInt(bold.length)];
    answer = parts[at].$1;
    question = [
      for (final (n, p) in parts.indexed) n == at ? questionBlank : p.$1,
    ].join();
  } else {
    if (_noSpaces.hasMatch(full)) return null;
    final words = [
      for (final m in _word.allMatches(full))
        if (m[0]!.length >= 3) m,
    ];
    if (words.isEmpty) return null;
    final m = words[rng.nextInt(words.length)];
    answer = m[0]!;
    question = full.replaceRange(m.start, m.end, questionBlank);
  }
  // Kalimat yang isinya hanya kata itu tidak memberi petunjuk apa pun.
  if (!_letter.hasMatch(question)) return null;
  final o = _options(answer, pool, rng);
  if (o == null) return null;
  return QuizItem(
    source: d.title,
    instruction: 'Isi bagian yang kosong',
    before: _before(d, i),
    question: question,
    hint: line.meaning,
    options: o.options,
    correct: o.correct,
    sentence: full,
    meaning: line.meaning,
  );
}

/// Pilih kalimat yang membalas kalimat sebelumnya.
QuizItem? _reply(ConversationDraft d, int i, Random rng) {
  if (i == 0 || d.lines[i].speaker == d.lines[i - 1].speaker) return null;
  final line = d.lines[i];
  final others = [
    for (final (n, l) in d.lines.indexed)
      if (n != i && n != i - 1) plainText(l.sentence),
  ]..shuffle(rng);
  final o = _options(plainText(line.sentence), others, rng);
  if (o == null) return null;
  return QuizItem(
    source: d.title,
    instruction: line.speaker.isEmpty
        ? 'Pilih balasannya'
        : 'Apa balasan ${line.speaker}?',
    before: _before(d, i),
    question: '',
    options: o.options,
    correct: o.correct,
    sentence: plainText(line.sentence),
    meaning: line.meaning,
  );
}

/// Pilih arti kalimat.
QuizItem? _meaning(ConversationDraft d, int i, Random rng) {
  final line = d.lines[i];
  if (line.meaning.isEmpty) return null;
  final others = [
    for (final (n, l) in d.lines.indexed)
      if (n != i) l.meaning,
  ]..shuffle(rng);
  final o = _options(line.meaning, others, rng);
  if (o == null) return null;
  return QuizItem(
    source: d.title,
    instruction: 'Apa artinya?',
    question: plainText(line.sentence),
    options: o.options,
    optionsForeign: false,
    correct: o.correct,
    sentence: plainText(line.sentence),
    meaning: line.meaning,
  );
}
