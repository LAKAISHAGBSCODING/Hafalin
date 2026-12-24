import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/answer_grader.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/text_utils.dart';
import 'package:hafalin/domain/word_view.dart';

void main() {
  const g = AnswerGrader();

  group('8.1 normalisasi', () {
    test('abaikan huruf besar/kecil, spasi berlebih, tanda baca di akhir', () {
      final r = g.grade(
        input: '  RUMAH   besar!!  ',
        expectedField: 'rumah besar',
      );
      expect(r.outcome, GradeOutcome.correct);
    });

    test('tanda baca di tengah tidak diabaikan', () {
      expect(normalizeAnswer('ja, bitte.'), 'ja, bitte');
    });

    test('jawaban kosong salah', () {
      expect(
        g.grade(input: '   ', expectedField: 'x').outcome,
        GradeOutcome.wrong,
      );
    });
  });

  group('8.2 jawaban dengan titik koma', () {
    test('cocok dengan salah satu jawaban: benar', () {
      final r = g.grade(
        input: 'der Wagen',
        expectedField: 'das Auto; der Wagen',
        german: true,
      );
      expect(r.outcome, GradeOutcome.correct);
      expect(r.matchedForm, 'der Wagen');
    });
  });

  group('8.3 ae/oe/ue/ss untuk Jerman', () {
    test('ae/oe/ue/ss diterima dan bentuk tepat dikembalikan', () {
      final r = g.grade(
        input: 'die Strasse',
        expectedField: 'die Straße',
        german: true,
      );
      expect(r.outcome, GradeOutcome.correct);
      expect(r.viaFolding, isTrue);
      expect(r.matchedForm, 'die Straße');
      expect(
        g.grade(input: 'schoen', expectedField: 'schön', german: true).outcome,
        GradeOutcome.correct,
      );
      expect(
        g.grade(input: 'muede', expectedField: 'müde', german: true).outcome,
        GradeOutcome.correct,
      );
      expect(
        g
            .grade(input: 'maedchen', expectedField: 'Mädchen', german: true)
            .outcome,
        GradeOutcome.correct,
      );
    });

    test('bukan bahasa Jerman: lipatan tidak berlaku', () {
      final r = g.grade(input: 'schoen', expectedField: 'schön');
      expect(r.outcome, isNot(GradeOutcome.correct));
    });
  });

  group('8.4 kata lain dengan arti yang sama', () {
    test('tidak dihitung salah', () {
      final r = g.grade(
        input: 'der Wagen',
        expectedField: 'das Auto',
        german: true,
        otherWordAnswers: ['der Wagen'],
      );
      expect(r.outcome, GradeOutcome.otherWord);
    });

    test('otherAcceptableAnswers mencari kata dengan arti Indonesia sama', () {
      const a = WordData(id: 1, indonesian: 'mobil', foreign: 'das Auto');
      const b = WordData(id: 2, indonesian: 'mobil', foreign: 'der Wagen');
      const c = WordData(id: 3, indonesian: 'rumah', foreign: 'das Haus');
      expect(otherAcceptableAnswers(a, [a, b, c], Direction.idToForeign), [
        'der Wagen',
      ]);
    });
  });

  group('8.5 artikel', () {
    test('artikel salah: salah dengan pesan artikel', () {
      final r = g.grade(
        input: 'der Auto',
        expectedField: 'das Auto',
        german: true,
      );
      expect(r.outcome, GradeOutcome.wrong);
      expect(r.articleProblem, isTrue);
    });

    test('artikel tidak ditulis: salah dengan pesan artikel', () {
      final r = g.grade(input: 'Auto', expectedField: 'das Auto', german: true);
      expect(r.outcome, GradeOutcome.wrong);
      expect(r.articleProblem, isTrue);
    });

    test('artikel tidak diwajibkan: kata benda saja benar', () {
      final r = g.grade(
        input: 'Auto',
        expectedField: 'das Auto',
        german: true,
        requireArticle: false,
      );
      expect(r.outcome, GradeOutcome.correct);
    });

    test('artikel tidak diwajibkan tapi artikel salah tetap salah', () {
      final r = g.grade(
        input: 'der Auto',
        expectedField: 'das Auto',
        german: true,
        requireArticle: false,
      );
      expect(r.outcome, GradeOutcome.wrong);
      expect(r.articleProblem, isTrue);
    });
  });

  group('8.6 hampir', () {
    test('beda 1 huruf, minimal 5 huruf: hampir', () {
      expect(
        g.grade(input: 'scool', expectedField: 'school').outcome,
        GradeOutcome.almost,
      );
      expect(
        g.grade(input: 'shcool', expectedField: 'school').outcome,
        isNot(GradeOutcome.almost),
      );
      expect(
        g.grade(input: 'schoal', expectedField: 'school').outcome,
        GradeOutcome.almost,
      );
    });

    test('jawaban kurang dari 5 huruf: salah', () {
      expect(
        g.grade(input: 'hous', expectedField: 'haus').outcome,
        GradeOutcome.wrong,
      );
    });
  });

  group('8.7 lainnya salah', () {
    test('jauh berbeda: salah', () {
      final r = g.grade(
        input: 'katze',
        expectedField: 'der Hund',
        german: true,
      );
      expect(r.outcome, GradeOutcome.wrong);
      expect(r.articleProblem, isFalse);
    });
  });

  group('alat bantu teks', () {
    test('isOneEditApart', () {
      expect(isOneEditApart('abcde', 'abxde'), isTrue);
      expect(isOneEditApart('abcde', 'abde'), isTrue);
      expect(isOneEditApart('abcde', 'abcdef'), isTrue);
      expect(isOneEditApart('abcde', 'abcde'), isFalse);
      expect(isOneEditApart('abcde', 'axcdy'), isFalse);
    });

    test('artikel dikenali dari jawaban pertama', () {
      expect(articleOfField('das Auto; der Wagen')?.article, 'das');
      expect(articleOfField('Auto; der Wagen'), isNull);
    });
  });
}
