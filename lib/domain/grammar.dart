import 'dart:convert';

import 'categories.dart';
import 'import_parser.dart' show ImportIssue;
import 'levels.dart';
import 'marked_text.dart';
import 'study_import.dart';
import 'text_utils.dart';

export 'marked_text.dart';

/// Satu contoh kalimat di materi grammar.
class GrammarExample {
  const GrammarExample(this.sentence, [this.meaning = '']);
  final String sentence;
  final String meaning;

  @override
  bool operator ==(Object other) =>
      other is GrammarExample &&
      other.sentence == sentence &&
      other.meaning == meaning;

  @override
  int get hashCode => Object.hash(sentence, meaning);
}

/// Contoh disimpan di satu kolom sebagai JSON: `[["kalimat","arti"], ...]`.
String encodeExamples(List<GrammarExample> list) => jsonEncode([
  for (final e in list) [e.sentence, e.meaning],
]);

List<Object?>? _decodeList(String text) {
  try {
    final raw = jsonDecode(text);
    return raw is List ? raw : null;
  } on FormatException {
    return null;
  }
}

/// Null kalau isinya rusak.
List<GrammarExample>? tryDecodeExamples(String text) {
  final raw = _decodeList(text);
  if (raw == null) return null;
  final out = <GrammarExample>[];
  for (final e in raw) {
    if (e case [final String sentence, final String meaning]) {
      out.add(GrammarExample(sentence, meaning));
    } else {
      return null;
    }
  }
  return out;
}

/// Bagian kosong di soal.
const questionBlank = '___';

/// Satu soal pilihan. [answer] selalu salah satu dari [options].
class GrammarQuestion {
  const GrammarQuestion({
    required this.question,
    required this.options,
    required this.answer,
    this.reason = '',
  });
  final String question;
  final List<String> options;
  final String answer;
  final String reason;

  bool get hasBlank => question.contains(questionBlank);

  /// Rapikan dan periksa isian. [options] dipisah titik koma. Salah satu dari
  /// kedua hasilnya selalu null.
  static ({GrammarQuestion? value, String? error}) parse({
    required String question,
    required String options,
    required String answer,
    String reason = '',
  }) {
    ({GrammarQuestion? value, String? error}) fail(String e) =>
        (value: null, error: e);
    final q = plainText(question)
        .replaceAll(RegExp(r'_{2,}'), questionBlank)
        .trim();
    if (q.isEmpty) return fail('Soalnya masih kosong');
    final list = <String>[];
    for (final o in options.split(RegExp('[;；]'))) {
      final t = plainText(o).trim();
      if (t.isNotEmpty && !list.contains(t)) list.add(t);
    }
    if (list.length < 2) {
      return fail('Soal butuh minimal 2 pilihan, dipisah titik koma');
    }
    final a = plainText(answer).trim();
    if (a.isEmpty) return fail('Jawaban soalnya masih kosong');
    var match = list.contains(a) ? a : null;
    if (match == null) {
      // Beda huruf besar atau tanda baca boleh, asal hanya cocok dengan satu.
      final close = [
        for (final o in list)
          if (normalizeAnswer(o) == normalizeAnswer(a)) o,
      ];
      if (close.length == 1) match = close.single;
    }
    if (match == null) return fail('Jawaban "$a" tidak ada di pilihannya');
    return (
      value: GrammarQuestion(
        question: q,
        options: list,
        answer: match,
        reason: reason.trim(),
      ),
      error: null,
    );
  }
}

/// Soal disimpan sebagai JSON: `[["soal",["a","b"],"a","alasan"], ...]`.
String encodeQuestions(List<GrammarQuestion> list) => jsonEncode([
  for (final q in list) [q.question, q.options, q.answer, q.reason],
]);

/// Null kalau isinya rusak.
List<GrammarQuestion>? tryDecodeQuestions(String text) {
  final raw = _decodeList(text);
  if (raw == null) return null;
  final out = <GrammarQuestion>[];
  for (final e in raw) {
    if (e
        case [
          final String question,
          final List<Object?> options,
          final String answer,
          final String reason,
        ]
        when options.every((o) => o is String) && options.contains(answer)) {
      out.add(
        GrammarQuestion(
          question: question,
          options: options.cast<String>(),
          answer: answer,
          reason: reason,
        ),
      );
    } else {
      return null;
    }
  }
  return out;
}

/// Isi satu materi grammar.
class GrammarDraft {
  const GrammarDraft({
    required this.title,
    this.level = '',
    this.category = '',
    this.explanation = '',
    this.examples = const [],
    this.questions = const [],
  });
  final String title;
  final String level;
  final String category;
  final String explanation;
  final List<GrammarExample> examples;
  final List<GrammarQuestion> questions;

  bool sameAs(GrammarDraft o) =>
      title == o.title &&
      level == o.level &&
      categoryKey(category) == categoryKey(o.category) &&
      explanation == o.explanation &&
      encodeExamples(examples) == encodeExamples(o.examples) &&
      encodeQuestions(questions) == encodeQuestions(o.questions);
}

/// "Akkusativ" dan " akkusativ" adalah judul yang sama. Dipakai juga untuk
/// percakapan.
String titleKey(String title) => categoryKey(plainText(title));

/// Nama kolom file grammar.
class GrammarColumns {
  static const title = 'Materi';
  static const level = 'Level';
  static const category = 'Kategori';
  static const explanation = 'Penjelasan';
  static const example = 'Contoh Kalimat';
  static const meaning = 'Arti Contoh Kalimat';
  static const question = 'Soal';
  static const options = 'Pilihan';
  static const answer = 'Jawaban';
  static const reason = 'Alasan';
  static const all = [
    title,
    level,
    category,
    explanation,
    example,
    meaning,
    question,
    options,
    answer,
    reason,
  ];

  /// Kolom file yang hanya menambah soal ke materi yang sudah ada.
  static const questionsOnly = [title, question, options, answer, reason];
}

class _Pending {
  _Pending(this.row, this.title);
  final int row;
  final String title;
  String level = '';
  String category = '';
  final explanations = <String>[];
  final examples = <GrammarExample>[];
  final questions = <GrammarQuestion>[];
}

/// Membaca file grammar. Satu baris berisi satu contoh dan/atau satu soal,
/// dan baris dengan Materi yang sama digabung menjadi satu materi.
class GrammarParser {
  const GrammarParser();

  static const _aliases = <String, List<String>>{
    GrammarColumns.title: ['materi', 'grammar', 'judul', 'topik'],
    GrammarColumns.level: ['level', 'tingkat'],
    GrammarColumns.category: ['kategori', 'kelompok'],
    GrammarColumns.explanation: ['penjelasan', 'aturan', 'keterangan'],
    GrammarColumns.example: ['contohkalimat', 'contoh'],
    GrammarColumns.meaning: ['articontohkalimat', 'articontoh', 'arti'],
    GrammarColumns.question: ['soal', 'pertanyaan'],
    GrammarColumns.options: ['pilihan', 'pilihanjawaban', 'opsi'],
    GrammarColumns.answer: ['jawaban', 'jawabanbenar', 'kunci'],
    GrammarColumns.reason: ['alasan', 'pembahasan'],
  };

  StudyImport<GrammarDraft> parse(
    List<List<String>> rows, {
    Map<String, ({int id, GrammarDraft draft})> existing = const {},
  }) {
    if (rows.isEmpty) return const StudyImport(fatalError: 'File kosong.');
    final sheet = StudySheet(rows, _aliases);
    if (sheet.looksLikeWords) {
      return const StudyImport(
        fatalError:
            'Ini file kosakata. Buka lewat menu Tambah dari file di halaman '
            'pembelajaran.',
      );
    }
    if (sheet.looksLikeConversation) {
      return const StudyImport(
        fatalError: 'Ini file percakapan. Buka lewat menu Percakapan.',
      );
    }
    if (!sheet.has(GrammarColumns.title)) {
      return const StudyImport(
        fatalError: 'Kolom Materi tidak ditemukan di baris pertama.',
      );
    }
    if (![
      GrammarColumns.explanation,
      GrammarColumns.example,
      GrammarColumns.question,
    ].any(sheet.has)) {
      return const StudyImport(
        fatalError:
            'Kolom Penjelasan, Contoh Kalimat, atau Soal tidak ditemukan.',
      );
    }

    final issues = <ImportIssue>[];
    final topics = <String, _Pending>{};
    _Pending? current;
    sheet.each(
      issues,
      onSkip: () => current = null,
      onRow: (rowNo, cell) {
        final title = cleanCategory(plainText(cell(GrammarColumns.title)));
        if (title.isNotEmpty) {
          current = topics.putIfAbsent(
            titleKey(title),
            () => _Pending(rowNo, title),
          );
        }
        // Materi yang kosong berarti lanjutan dari baris di atasnya.
        final topic = current;
        if (topic == null) {
          issues.add(ImportIssue(rowNo, 'Materi kosong'));
          return;
        }
        if (topic.level.isEmpty) {
          topic.level = cleanLevel(cell(GrammarColumns.level));
        }
        if (topic.category.isEmpty) {
          topic.category = cleanCategory(cell(GrammarColumns.category));
        }
        final explanation = cell(GrammarColumns.explanation);
        if (explanation.isNotEmpty &&
            !topic.explanations.contains(explanation)) {
          topic.explanations.add(explanation);
        }
        final example = GrammarExample(
          cell(GrammarColumns.example),
          cell(GrammarColumns.meaning),
        );
        if (example.sentence.isNotEmpty) {
          if (!topic.examples.contains(example)) topic.examples.add(example);
        } else if (example.meaning.isNotEmpty) {
          issues.add(
            ImportIssue(rowNo, 'Ada arti, tapi contoh kalimatnya kosong'),
          );
        }
        final q = (
          cell(GrammarColumns.question),
          cell(GrammarColumns.options),
          cell(GrammarColumns.answer),
        );
        if (q.$1.isEmpty && q.$2.isEmpty && q.$3.isEmpty) return;
        final parsed = GrammarQuestion.parse(
          question: q.$1,
          options: q.$2,
          answer: q.$3,
          reason: cell(GrammarColumns.reason),
        );
        if (parsed.error case final String e) {
          issues.add(ImportIssue(rowNo, e));
        } else if (!topic.questions.any(
          (o) => o.question == parsed.value!.question,
        )) {
          topic.questions.add(parsed.value!);
        }
      },
    );

    final ready = <GrammarDraft>[];
    final updates = <({int id, GrammarDraft draft})>[];
    for (final MapEntry(:key, value: p) in topics.entries) {
      final explanation = p.explanations.join('\n');
      final old = existing[key];
      if (explanation.isEmpty && p.examples.isEmpty && p.questions.isEmpty) {
        issues.add(ImportIssue(p.row, '"${p.title}" belum ada isinya'));
        continue;
      }
      if (old == null) {
        ready.add(
          GrammarDraft(
            title: p.title,
            level: p.level,
            category: p.category,
            explanation: explanation,
            examples: p.examples,
            questions: p.questions,
          ),
        );
        continue;
      }
      // Bagian yang kosong di file tidak menghapus isi lama.
      final o = old.draft;
      final draft = GrammarDraft(
        title: o.title,
        level: p.level.isEmpty ? o.level : p.level,
        category: p.category.isEmpty ? o.category : p.category,
        explanation: explanation.isEmpty ? o.explanation : explanation,
        examples: p.examples.isEmpty ? o.examples : p.examples,
        questions: p.questions.isEmpty ? o.questions : p.questions,
      );
      if (draft.sameAs(o)) {
        issues.add(ImportIssue(p.row, '"${p.title}" sudah ada'));
      } else {
        updates.add((id: old.id, draft: draft));
      }
    }
    issues.sort((a, b) => a.row.compareTo(b.row));
    return StudyImport(ready: ready, updates: updates, issues: issues);
  }
}
