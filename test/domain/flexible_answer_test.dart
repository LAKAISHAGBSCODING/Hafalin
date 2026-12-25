import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/spreadsheet.dart';
import 'package:hafalin/domain/answer_grader.dart';
import 'package:hafalin/domain/backup_format.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/text_utils.dart';
import 'package:hafalin/domain/word_view.dart';

void main() {
  GradeOutcome grade(String input, String field, {bool german = false}) =>
      const AnswerGrader()
          .grade(input: input, expectedField: field, german: german)
          .outcome;

  test('garis miring memisahkan jawaban', () {
    for (final a in ['dieser', 'diese', 'dieses']) {
      expect(
        grade(a, 'dieser / diese / dieses', german: true),
        GradeOutcome.correct,
      );
    }
    expect(grade('jener', 'dieser / diese / dieses'), GradeOutcome.wrong);
  });

  test('garis miring di dalam kurung tidak memisahkan', () {
    expect(splitAlternatives('guru (pria/wanita); pengajar'), [
      'guru (pria/wanita)',
      'pengajar',
    ]);
  });

  test('artikel gabungan memakai kata benda yang sama', () {
    expect(splitAlternatives('der/die Angestellte'), [
      'der Angestellte',
      'die Angestellte',
    ]);
    expect(
      grade('der', 'der/die Angestellte', german: true),
      GradeOutcome.wrong,
    );
    expect(articleOfField('der/die Angestellte'), isNull);
    expect(articleOfField('das Auto; der Wagen')?.article, 'das');
    expect(splitAlternatives('die; pass away'), ['die', 'pass away']);
  });

  test('isi kurung tidak wajib diketik', () {
    for (final a in ['ini', 'ini (yang ini)', 'ini yang ini']) {
      expect(grade(a, 'ini (yang ini)'), GradeOutcome.correct);
    }
    expect(grade('yang ini', 'ini (yang ini)'), GradeOutcome.wrong);
    expect(grade('sich freuen', '(sich) freuen'), GradeOutcome.correct);
    expect(grade('Lehrerin', 'Lehrer(in)'), GradeOutcome.correct);
    expect(grade('hai', '(hai)'), GradeOutcome.correct);
  });

  test('isi kurung tetap membedakan arti', () {
    const er = WordData(id: 1, indonesian: 'dia (laki-laki)', foreign: 'er');
    const sie = WordData(id: 2, indonesian: 'dia (perempuan)', foreign: 'sie');
    expect(
      otherAcceptableAnswers(er, const [er, sie], Direction.idToForeign),
      isEmpty,
    );
  });

  test('teks suara tanpa kurung dan pemisah', () {
    expect(
      speakableText('dieser / diese (jamak); dieses'),
      'dieser, diese, dieses',
    );
    expect(speakableText('Das Auto ist rot.'), 'Das Auto ist rot.');
  });

  test('CSV dari prompt terbaca lengkap dengan Catatan', () {
    const text =
        '"Bahasa Indonesia","Bahasa Asing","Cara Baca","Contoh Kalimat",'
        '"Bahasa Indonesia yang Mirip","Catatan"\n'
        '"ini","dieser; diese; dieses","DI-zer / DI-ze / DI-zes",'
        '"Dieser Kaffee ist gut.","","dieser untuk kata der, diese untuk die"\n'
        '"mobil","das Auto; der Wagen","das AU-to","Das Auto ist rot.",'
        '"otomotif",""\n';
    const sheet = Spreadsheet();
    final p = const ImportParser().parse(
      sheet.read('kata.csv', utf8.encode(text)),
    );
    expect(p.ready.length, 2);
    expect(p.issues, isEmpty);
    expect(p.ready.first.note, 'dieser untuk kata der, diese untuk die');
    expect(p.ready.last.mnemonic, 'otomotif');

    // Bagikan ke Excel lalu impor lagi: Catatan tidak hilang.
    final again = const ImportParser().parse(
      sheet.read('kata.xlsx', sheet.buildXlsx(p.ready)),
    );
    expect(again.ready.first.note, p.ready.first.note);
  });

  test('cadangan versi 1 tanpa Catatan diterima, versi 2 wajib ada', () {
    Map<String, Object?> backup(int version) => {
      'format': backupFormatId,
      'version': version,
      'data': {
        for (final t in backupSchema.keys) t: <Object?>[],
        'courses': [
          {
            'id': 1,
            'name': 'Jerman',
            'language': 'de',
            'customChars': '',
            'createdAt': '2026-12-01T00:00:00.000',
            'lastOpenedAt': null,
          },
        ],
        'words': [
          {
            'id': 1,
            'courseId': 1,
            'fileOrder': 1,
            'indonesian': 'mobil',
            'foreign': 'das Auto',
            'reading': '',
            'example': '',
            'mnemonic': '',
            'memorized': false,
            'level': 0,
            'memorizedAt': null,
            'lastReviewedAt': null,
            'nextReviewAt': null,
          },
        ],
      },
    };
    final old = const BackupValidator().validate(backup(1));
    expect(old.error, isNull);
    expect(old.data!['words']!.single['note'], '');
    expect(old.data!['words']!.single['exampleMeaning'], '');
    expect(old.data!['words']!.single['starred'], isFalse);
    expect(old.data!['words']!.single['category'], '');
    expect(const BackupValidator().validate(backup(2)).ok, isFalse);
  });
}
