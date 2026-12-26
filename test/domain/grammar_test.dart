import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/spreadsheet.dart';
import 'package:hafalin/domain/ai_prompt.dart';
import 'package:hafalin/domain/backup_format.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/study_import.dart';

const _header = [
  GrammarColumns.title,
  GrammarColumns.explanation,
  GrammarColumns.example,
  GrammarColumns.meaning,
];
const _choice = PromptChoice(level: 'A1', count: 5);

void main() {
  StudyImport<GrammarDraft> read(
    List<List<String>> rows, {
    Map<String, ({int id, GrammarDraft draft})> existing = const {},
  }) => const GrammarParser().parse([_header, ...rows], existing: existing);

  group('Impor grammar', () {
    test('contoh CSV di prompt terbaca utuh', () {
      for (final code in ['de', 'ja', Language.other]) {
        final prompt = aiGrammarPrompt(Language.of(code), _choice);
        final csv = prompt.substring(
          prompt.indexOf('"Akkusativ","A1"'),
          prompt.indexOf('\n\nSebelum menjawab'),
        );
        final p = const GrammarParser().parse(
          const Spreadsheet().read(
            'a.csv',
            utf8.encode('"${GrammarColumns.all.join('","')}"\n$csv\n'),
          ),
        );
        expect((p.fatalError, p.issues.length), (null, 0));
        final d = p.ready.single;
        expect((d.level, d.category), ('A1', 'Kasus'));
        expect((d.examples.length, d.questions.length), (2, 2));
        expect(d.questions.first.answer, 'den');
        expect(
          explanationLines(d.explanation).where((l) => l.bullet).length,
          3,
        );
      }
    });

    test('prompt memuat level, topik, dan materi yang sudah ada', () {
      final de = Language.of('de');
      final p = aiGrammarPrompt(
        de,
        const PromptChoice(level: 'B1', count: 3, topic: 'kata depan'),
        existing: const [
          GrammarDraft(title: 'Kata "tanya"', category: 'Kalimat'),
        ],
      );
      expect(p, contains('"${GrammarColumns.all.join('","')}"'));
      expect(p, contains('Level: B1 · Menengah. Jumlah: 3 materi.'));
      expect(p, contains('Materi: kata depan'));
      expect(p, contains("jangan dibuat lagi: Kata 'tanya'"));
      expect(p, contains('Kategori yang sudah ada: Kalimat'));
      expect(aiGrammarPrompt(de, _choice), isNot(contains('dibuat lagi')));
    });

    test('prompt soal: hasilnya hanya menambah soal ke materi lama', () {
      const old = GrammarDraft(title: 'Akkusativ', explanation: 'lama');
      final prompt = aiGrammarQuestionsPrompt(Language.of('de'), const [old]);
      final lines = prompt.split('\n');
      final header = lines.firstWhere((l) => l.startsWith('"Materi"'));
      final row = lines.firstWhere((l) => l.startsWith('"Akkusativ"'));
      final p = const GrammarParser().parse(
        const Spreadsheet().read('a.csv', utf8.encode('$header\n$row\n')),
        existing: {'akkusativ': (id: 1, draft: old)},
      );
      expect((p.issues.length, p.updates.length), (0, 1));
      final d = p.updates.single.draft;
      expect((d.explanation, d.questions.length), ('lama', 1));
    });

    test('soal yang jawabannya tidak ada di pilihan dilewati', () {
      ({GrammarQuestion? value, String? error}) q(String o, String a) =>
          GrammarQuestion.parse(
            question: 'Er kauft ____ Tisch.',
            options: o,
            answer: a,
          );
      expect(q('der; den; den', 'den').value!.options, ['der', 'den']);
      expect(q('der; den', 'den').value!.question, 'Er kauft ___ Tisch.');
      expect(q('der; den', 'Den.').value!.answer, 'den');
      expect(q('Den; den', 'DEN').error, contains('tidak ada'));
      expect(q('der; den', 'dem').error, contains('tidak ada'));
      expect(q('den', 'den').error, contains('minimal 2'));
    });

    test('template terbaca lagi', () {
      const s = Spreadsheet();
      final p = const GrammarParser().parse(
        s.read('a.xlsx', s.grammarTemplate()),
      );
      expect(p.issues, isEmpty);
      expect(
        p.ready.map((d) => (d.title, d.examples.length, d.questions.length)),
        [('Akkusativ', 2, 2), ('Kalimat tanya', 1, 0)],
      );
    });

    test('baris digabung per materi, yang kosong ikut baris di atasnya', () {
      final p = read([
        ['Dativ', r'satu\ndua', 'A.', 'a'],
        ['Tanya', 'x', '', ''],
        ['**dativ** ', r'satu\ndua', 'B.', ''],
        ['', '', 'C.', 'c'],
        ['', '', 'C.', 'c'],
      ]);
      expect(p.issues, isEmpty);
      expect(p.ready.first.title, 'Dativ');
      expect(p.ready.first.explanation, 'satu\ndua');
      expect(p.ready.first.examples, const [
        GrammarExample('A.', 'a'),
        GrammarExample('B.'),
        GrammarExample('C.', 'c'),
      ]);
    });

    test('baris bermasalah dilewati dengan alasan', () {
      final p = read([
        ['', 'tanpa materi', '', ''],
        ['Dativ', 'x', 'A.', 'a'],
        ['Lain', 'x', 'B.', 'b', 'lebih'],
        ['', '', 'C.', 'c'],
        ['Kosong', '', '', ''],
        ['Dativ', '', '', 'arti saja'],
      ]);
      expect(p.issues.map((i) => i.row), [2, 4, 5, 6, 7]);
      expect(p.ready.single.examples.length, 1);
    });

    test('materi lama diperbarui, bagian kosong tidak menghapus', () {
      const old = GrammarDraft(
        title: 'Dativ',
        explanation: 'lama',
        examples: [GrammarExample('A.', 'a')],
      );
      final existing = {'dativ': (id: 7, draft: old)};
      final p = read([
        ['dativ', 'baru', '', ''],
      ], existing: existing);
      expect(p.ready, isEmpty);
      final u = p.updates.single;
      expect(u.id, 7);
      expect((u.draft.title, u.draft.explanation), ('Dativ', 'baru'));
      expect(u.draft.examples, old.examples);

      final same = read([
        ['Dativ', 'lama', 'A.', 'a'],
      ], existing: existing);
      expect((same.updates.length, same.issues.length), (0, 1));
    });

    test('file yang tertukar diberi tahu tempatnya', () {
      expect(
        const GrammarParser().parse([ImportColumns.all]).fatalError,
        contains('file kosakata'),
      );
      expect(
        const ImportParser().parse([_header]).fatalError,
        contains('file grammar'),
      );
    });
  });

  test('tanda tebal dipisah dari teksnya', () {
    expect(boldParts('Ich trinke **den** Kaffee'), [
      ('Ich trinke ', false),
      ('den', true),
      (' Kaffee', false),
    ]);
    expect(plainText('**a** b ** c'), 'a b ** c');
  });

  test('cadangan: contoh rusak ditolak, cadangan lama tetap terbaca', () {
    Map<String, Object?> backup(
      int version, [
      String? examples,
      String questions = '[]',
    ]) => {
      'format': backupFormatId,
      'version': version,
      'data': {
        'courses': [
          {
            'id': 1,
            'name': 'Jerman',
            'language': 'de',
            'customChars': '',
            'createdAt': '2026-12-01T00:00:00.000',
          },
        ],
        for (final t in [
          'words',
          'sessions',
          'answerLogs',
          'statusLogs',
          'kilatRecords',
          'settings',
        ])
          t: <Object?>[],
        if (examples != null)
          'grammarTopics': <Object?>[
            {
              'id': 1,
              'courseId': 1,
              'fileOrder': 1,
              'title': 'Dativ',
              'explanation': '',
              'examples': examples,
              'level': '',
              'category': '',
              'questions': questions,
            },
          ],
        if (version >= 7) 'conversations': <Object?>[],
      },
    };
    const v = BackupValidator();
    expect(v.validate(backup(5)).counts['grammarTopics'], 0);
    expect(v.validate(backup(6)).ok, isFalse);
    expect(v.validate(backup(6, '[["A.","a"]]')).ok, isTrue);
    expect(v.validate(backup(6, '[["A."]]')).ok, isFalse);
    expect(v.validate(backup(6, 'rusak')).ok, isFalse);
    expect(v.validate(backup(7, '[]', '[["a",["b","c"],"b",""]]')).ok, isTrue);
    expect(v.validate(backup(7, '[]', '[["a",["b","c"],"d",""]]')).ok, isFalse);
  });
}
