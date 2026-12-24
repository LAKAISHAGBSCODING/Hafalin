import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/answer_grader.dart';
import 'package:hafalin/domain/confusion.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/sentence_gap.dart';
import 'package:hafalin/domain/word_view.dart';

WordData w(int id, String indo, String foreign, [String example = '']) =>
    WordData(id: id, indonesian: indo, foreign: foreign, example: example);

void main() {
  group('Lengkapi Kalimat', () {
    GradeOutcome grade(SentenceGap g, String input) => const AnswerGrader()
        .grade(
          input: input,
          expectedField: g.expectedField,
          german: true,
          otherWordAnswers: g.otherForms,
        )
        .outcome;

    test('kata benda dikosongkan tanpa artikelnya', () {
      final g = sentenceGap(
        w(1, 'mobil', 'das Auto; der Wagen', 'Das Auto ist rot.'),
      )!;
      expect(g.question, 'Das _____ ist rot.');
      expect(g.answer, 'Auto');
      expect(grade(g, 'auto'), GradeOutcome.correct);
      expect(grade(g, 'das Auto'), GradeOutcome.correct);
      expect(grade(g, 'der Auto'), GradeOutcome.wrong);
      expect(grade(g, 'Wagen'), GradeOutcome.otherWord);
    });

    test('memakai bentuk yang ada di kalimat', () {
      final g = sentenceGap(
        w(1, 'ini', 'dieser; diese; dieses', 'Diese Frau ist nett.'),
      )!;
      expect(g.question, '_____ Frau ist nett.');
      expect(g.answer, 'Diese');
      expect(grade(g, 'diese'), GradeOutcome.correct);
      expect(grade(g, 'dieses'), GradeOutcome.otherWord);
    });

    test('hanya kata utuh, dan semua kemunculannya', () {
      expect(sentenceGap(w(1, 'di', 'in', 'Ich bin hier.')), isNull);
      expect(sentenceGap(w(1, 'es', 'Eis', '')), isNull);
      expect(sentenceGap(w(1, 'halo', 'hallo', 'Hallo!')), isNull);
      expect(
        sentenceGap(w(1, 'tua', 'alt', 'Der älteste ist alt.')),
        isNotNull,
      );
      expect(
        sentenceGap(w(1, 'dan', 'und', 'Du und ich und er.'))!.parts.length,
        3,
      );
    });

    test('bahasa tanpa spasi', () {
      expect(sentenceGap(w(1, 'air', '水', '水を飲みます。'))!.question, '_____を飲みます。');
    });
  });

  group('Sering Tertukar', () {
    final words = [
      w(1, 'mobil', 'das Auto'),
      w(2, 'anjing', 'der Hund'),
      w(3, 'kendaraan', 'das Auto'),
    ];

    test('mengenali kata lain yang diketik', () {
      int? find(String s) => confusedWord(
        input: s,
        target: words[0],
        course: words,
        answerForeign: true,
      );
      expect(find('der Hund'), 2);
      expect(find('hund'), 2);
      expect(find('Auto'), isNull);
      expect(find('xx'), isNull);
    });

    test('muncul setelah dua kali, hilang setelah keduanya benar', () {
      const rule = ConfusionRule();
      const salah = AnswerResult.salah, benar = AnswerResult.benar;
      const one = [ConfusionLog(1, salah, 2)];
      expect(rule.pairs(one), isEmpty);
      const two = [...one, ConfusionLog(2, salah, 1)];
      expect(rule.pairs(two).single.count, 2);
      const half = [
        ...two,
        ConfusionLog(1, benar, null),
        ConfusionLog(1, benar, null),
        ConfusionLog(2, benar, null),
      ];
      expect(rule.pairs(half), hasLength(1));
      expect(
        rule.pairs([...half, const ConfusionLog(2, benar, null)]),
        isEmpty,
      );
    });
  });
}
