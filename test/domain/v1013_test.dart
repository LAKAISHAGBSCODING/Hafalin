import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/app_info.dart';
import 'package:hafalin/data/spreadsheet.dart';
import 'package:hafalin/domain/ai_prompt.dart';
import 'package:hafalin/domain/backup_reminder.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/sentence_gap.dart';
import 'package:hafalin/domain/stages.dart';
import 'package:hafalin/domain/word_view.dart';

void main() {
  const parser = ImportParser();
  ImportPreview csv(List<int> bytes) => parser.parse(
    const Spreadsheet().read('a.csv', Uint8List.fromList(bytes)),
  );

  test('versi di Pengaturan sama dengan pubspec.yaml', () {
    final v = RegExp(
      r'^version: ([\d.]+)\+',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(appVersion, v!.group(1));
  });

  group('Impor memperbarui kata lama', () {
    const old = WordData(
      id: 7,
      indonesian: 'rumah',
      foreign: 'das Haus',
      reading: 'das haus',
      example: 'Das Haus.',
      exampleMeaning: 'Rumah itu.',
      mnemonic: 'house',
    );
    final existing = {pairKey('rumah', 'das Haus'): old};

    test('isi baru jadi pembaruan, kolom kosong tidak menghapus', () {
      final p = parser.parse([
        ImportColumns.all,
        ['Rumah', 'das Haus', '', 'Mein Haus.', '', '', 'jamak: Häuser'],
      ], existing: existing);
      expect(p.ready, isEmpty);
      final u = p.updates.single;
      expect(u.wordId, 7);
      expect(u.draft.indonesian, 'rumah');
      expect(u.draft.reading, 'das haus');
      expect(u.draft.example, 'Mein Haus.');
      // Arti lama milik kalimat lama, jadi tidak dipakai.
      expect(u.draft.exampleMeaning, '');
      expect(u.draft.mnemonic, 'house');
      expect(u.draft.note, 'jamak: Häuser');
    });

    test('isi sama tetap dilewati', () {
      final p = parser.parse([
        ImportColumns.all,
        ['rumah', 'das Haus', 'das haus', '', '', ''],
      ], existing: existing);
      expect(p.updates, isEmpty);
      expect(p.issues.single.reason, 'Sudah ada di pembelajaran ini');
    });
  });

  group('Jenis teks CSV', () {
    const text = 'Bahasa Indonesia,Bahasa Asing\nhijau,grün\n';

    test('UTF-8, UTF-16, dan Windows-1252 terbaca', () {
      final utf16 = [
        0xFF,
        0xFE,
        for (final c in text.codeUnits) ...[c & 255, c >> 8],
      ];
      for (final b in [
        utf8.encode(text),
        [0xEF, 0xBB, 0xBF, ...utf8.encode(text)],
        utf16,
        latin1.encode(text),
      ]) {
        expect(csv(b).ready.single.foreign, 'grün');
      }
      final guess = Spreadsheet.decodeText(
        Uint8List.fromList([0x80, ...latin1.encode('ü')]),
      );
      expect(guess.text, '€ü');
      expect(guess.guessed, isTrue);
    });

    test('pembatas blok kode dibuang', () {
      expect(csv(utf8.encode('```csv\n$text```\n')).ready.length, 1);
    });

    test('koma tanpa tanda kutip dilaporkan, bukan digeser diam-diam', () {
      final p = csv(
        utf8.encode(
          'Bahasa Indonesia,Bahasa Asing,Contoh Kalimat\nya,ja,Ja, bitte\n',
        ),
      );
      expect(p.ready, isEmpty);
      expect(p.issues.single.reason, contains('tanda kutip'));
    });
  });

  test('contoh di prompt AI lolos impor untuk semua bahasa', () {
    for (final l in Language.all) {
      final lines = aiCsvPrompt(l).split('\n');
      final rows = lines.where((x) => x.startsWith('"')).join('\n');
      final p = csv(utf8.encode(rows));
      expect(p.fatalError, isNull);
      expect(p.issues, isEmpty);
      expect(p.ready.length, 2);
      expect(p.ready.every((w) => w.note.isNotEmpty), isTrue);
      expect(p.ready.first.category, 'Kata tunjuk');
      expect(p.ready.first.exampleMeaning, 'Kopi ini enak.');
      expect(p.ready.last.mnemonic, 'otomotif');
      // Contoh kalimatnya bisa dipakai untuk Lengkapi Kalimat.
      for (final d in p.ready) {
        final word = WordData(
          id: 1,
          indonesian: d.indonesian,
          foreign: d.foreign,
          example: d.example,
        );
        expect(sentenceGap(word), isNotNull);
      }
    }
    expect(aiCsvPrompt(Language.of('de')), contains('wajib memakai der/die/'));
    expect(
      aiCsvPrompt(Language.of('en')),
      isNot(contains('wajib memakai der')),
    );
  });

  test('kata yang turun tidak mengunci bagian yang pernah terbuka', () {
    final words = [(1, 1, false), (2, 2, true), (3, 3, false), (4, 4, false)];
    final fresh = StagePlan.build(words, 2);
    expect(fresh.stateOf(fresh.stages[1]), StageState.locked);
    final lapsed = StagePlan.build(words, 1, lapsed: {1});
    expect(lapsed.stages.map(lapsed.stateOf), [
      StageState.current,
      StageState.done,
      StageState.current,
      StageState.locked,
    ]);
    expect(lapsed.current!.number, 1);
  });

  test('pengingat cadangan', () {
    const r = BackupReminder();
    final now = DateTime(2026, 12, 25);
    bool ask({DateTime? last, DateTime? snooze, int hafal = 3, int age = 30}) =>
        r.shouldRemind(
          now: now,
          since: DateTime(2026, 12, 25 - age),
          memorized: hafal,
          lastBackup: last,
          snoozedAt: snooze,
        );
    expect(ask(), isTrue);
    expect(ask(age: 5), isFalse);
    expect(ask(hafal: 0), isFalse);
    expect(ask(last: DateTime(2026, 12, 20)), isFalse);
    expect(ask(last: DateTime(2026, 12, 11)), isTrue);
    expect(ask(snooze: DateTime(2026, 12, 20)), isFalse);
    expect(ask(snooze: DateTime(2026, 12, 18)), isTrue);
    expect(r.describe(null, now), 'Belum pernah dicadangkan');
    expect(
      r.describe(DateTime(2026, 12, 11), now),
      'Terakhir dicadangkan 14 hari lalu',
    );
  });
}
