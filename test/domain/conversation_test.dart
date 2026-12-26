import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/spreadsheet.dart';
import 'package:hafalin/domain/ai_prompt.dart';
import 'package:hafalin/domain/conversation.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/levels.dart';
import 'package:hafalin/domain/quiz.dart';

const _cafe = ConversationDraft(
  title: 'Memesan kopi',
  lines: [
    ConversationLine('Pelayan', 'Guten Tag! Was **möchten** Sie?', 'Mau apa?'),
    ConversationLine('Lena', 'Einen **Kaffee**, bitte.', 'Kopi.'),
    ConversationLine('Pelayan', 'Mit **Milch** und Zucker?', 'Pakai susu?'),
    ConversationLine('Lena', 'Nur Milch, danke.', 'Susu saja.'),
    ConversationLine('Pelayan', 'Das macht drei Euro.', 'Tiga euro.'),
  ],
);

void main() {
  test('level dirapikan', () {
    expect(cleanLevel(' a1 '), 'A1');
    expect(cleanLevel('B1 (menengah)'), 'B1');
    expect(cleanLevel('Pemula'), 'A1');
    expect(cleanLevel('N5'), 'N5');
    expect(cleanLevel(''), '');
  });

  group('Impor percakapan', () {
    test('contoh di prompt dan template terbaca utuh', () {
      final prompt = aiConversationPrompt(
        Language.of('en'),
        const PromptChoice(level: 'A2', count: 3),
        existing: const [_cafe],
        words: ['das "Auto"'],
      );
      expect(prompt, contains("das 'Auto'"));
      expect(prompt, contains('jangan dibuat lagi: Memesan kopi'));
      final csv = prompt.substring(
        prompt.lastIndexOf('"Memesan kopi","A1","Makan dan minum","Lena'),
        prompt.indexOf('\n\nSebelum menjawab'),
      );
      const s = Spreadsheet();
      for (final rows in [
        s.read(
          'a.csv',
          utf8.encode('"${ConversationColumns.all.join('","')}"\n$csv\n'),
        ),
        s.read('a.xlsx', s.conversationTemplate()),
      ]) {
        final p = const ConversationParser().parse(rows);
        expect((p.fatalError, p.issues.length), (null, 0));
        final d = p.ready.single;
        expect((d.lines.length, d.level), (3, 'A1'));
        expect(d.speakers, ['Pelayan', 'Lena']);
        expect(d.situation, 'Lena memesan minuman di kafe.');
      }
    });

    test('kalimat yang sama boleh berulang, baris kosong dilewati', () {
      final p = const ConversationParser().parse([
        ['Judul', 'Pembicara', 'Kalimat', 'Arti'],
        ['', 'A', 'Ja.', 'Ya.'],
        ['Tes', 'A', 'Ja.', 'Ya.'],
        ['', 'B', 'Ja.', 'Ya.'],
        ['', 'A', '', 'Tanpa kalimat'],
      ]);
      expect(p.ready.single.lines.length, 2);
      expect(p.issues.map((i) => i.row), [2, 5]);
    });

    test('percakapan lama diperbarui, file tertukar diberi tahu', () {
      final p = const ConversationParser().parse(
        [
          ['Judul', 'Kalimat'],
          ['memesan  KOPI', 'Hallo!'],
        ],
        existing: {titleKey(_cafe.title): (id: 4, draft: _cafe)},
      );
      expect(p.updates.single.id, 4);
      expect(p.updates.single.draft.title, 'Memesan kopi');
      const c = ConversationParser();
      expect(c.parse([GrammarColumns.all]).fatalError, contains('grammar'));
      expect(c.parse([ImportColumns.all]).fatalError, contains('kosakata'));
      expect(
        const GrammarParser().parse([ConversationColumns.all]).fatalError,
        contains('percakapan'),
      );
      expect(
        const ImportParser().parse([ConversationColumns.all]).fatalError,
        contains('percakapan'),
      );
    });
  });

  group('Soal', () {
    test('percakapan: satu jawaban benar, tanpa pilihan ganda', () {
      final kinds = <String>{};
      for (var seed = 0; seed < 200; seed++) {
        final items = conversationQuiz(_cafe, Random(seed));
        expect(items.length, _cafe.lines.length);
        for (final q in items) {
          kinds.add(q.instruction);
          expect(q.options.toSet().length, q.options.length);
          expect(q.options.length, inInclusiveRange(3, 4));
          if (q.question.contains(questionBlank)) {
            expect(q.question.replaceAll(questionBlank, q.answer), q.sentence);
          }
        }
      }
      expect(kinds, containsAll(['Apa artinya?', 'Isi bagian yang kosong']));
      expect(kinds, contains('Apa balasan Lena?'));
    });

    test('percakapan yang terlalu pendek tidak punya soal', () {
      const d = ConversationDraft(
        title: 'a',
        lines: [ConversationLine('A', 'Hallo!', 'Halo!')],
      );
      expect(conversationQuiz(d, Random(1)), isEmpty);
    });

    test('bahasa tanpa spasi memakai bagian yang ditebalkan', () {
      const d = ConversationDraft(
        title: 'a',
        lines: [
          ConversationLine('A', '**水**をください。'),
          ConversationLine('A', '**お茶**をください。'),
          ConversationLine('A', '**コーヒー**です。'),
          ConversationLine('A', 'はい。'),
        ],
      );
      final items = conversationQuiz(d, Random(3));
      expect(items.length, 3);
      expect(items.map((q) => q.answer), ['水', 'お茶', 'コーヒー']);
    });

    test('grammar: pilihan diacak tapi jawabannya tetap', () {
      const d = GrammarDraft(
        title: 'Akkusativ',
        questions: [
          GrammarQuestion(
            question: 'Er kauft ___ Tisch.',
            options: ['der', 'den', 'dem'],
            answer: 'den',
          ),
        ],
      );
      for (var seed = 0; seed < 20; seed++) {
        final q = grammarQuiz([d, d], Random(seed), max: 1).single;
        expect((q.answer, q.sentence), ('den', 'Er kauft den Tisch.'));
      }
    });
  });
}
