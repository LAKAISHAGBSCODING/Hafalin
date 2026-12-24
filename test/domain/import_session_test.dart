import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/backup_format.dart';
import 'package:hafalin/domain/choice_builder.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/session_engine.dart';
import 'package:hafalin/domain/word_view.dart';
import 'package:hafalin/services/activity_tracker.dart';

void main() {
  group('Impor', () {
    const parser = ImportParser();
    final header = ImportColumns.all;

    test('baris tanpa kolom wajib dilewati dengan alasan', () {
      final p = parser.parse([
        header,
        ['mobil', 'das Auto', '', '', '', 'otomotif'],
        ['', 'das Haus', '', '', ''],
        ['apel', '', '', '', ''],
        ['', '', '', '', ''],
      ]);
      expect(p.ok, isTrue);
      expect(p.ready.length, 1);
      expect(p.ready.first.mnemonic, 'otomotif');
      expect(p.issues.map((i) => i.row), [3, 4]);
      expect(p.issues.first.reason, 'Bahasa Indonesia kosong');
    });

    test('duplikat di file dan yang sudah ada dilewati', () {
      final p = parser.parse(
        [
          header,
          ['mobil', 'das Auto'],
          ['Mobil', 'das  Auto'],
          ['rumah', 'das Haus'],
        ],
        existing: {
          pairKey('rumah', 'das Haus'): const WordData(
            id: 1,
            indonesian: 'rumah',
            foreign: 'das Haus',
          ),
        },
      );
      expect(p.ready.length, 1);
      expect(p.issues[0].reason, 'Duplikat dari baris 2');
      expect(p.issues[1].reason, 'Sudah ada di pembelajaran ini');
    });

    test('kolom wajib tidak ada: seluruh file ditolak', () {
      final p = parser.parse([
        ['Indo', 'Lain'],
        ['a', 'b'],
      ]);
      expect(p.ok, isFalse);
    });

    test('urutan kolom bebas, kolom opsional boleh tidak ada', () {
      final p = parser.parse([
        ['Bahasa Asing', 'Bahasa Indonesia'],
        ['der Hund', 'anjing'],
      ]);
      expect(p.ready.single.indonesian, 'anjing');
      expect(p.ready.single.foreign, 'der Hund');
    });
  });

  group('4 Pilihan', () {
    test('pengecoh tidak boleh ikut benar', () {
      const words = [
        WordData(id: 1, indonesian: 'mobil', foreign: 'das Auto'),
        WordData(id: 2, indonesian: 'mobil', foreign: 'der Wagen'),
        WordData(id: 3, indonesian: 'rumah', foreign: 'das Haus'),
        WordData(id: 4, indonesian: 'anjing', foreign: 'der Hund'),
        WordData(id: 5, indonesian: 'kucing', foreign: 'die Katze'),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final q = const ChoiceBuilder().build(
          words[0],
          words,
          Direction.idToForeign,
          Random(seed),
        )!;
        expect(q.options.length, 4);
        expect(q.options[q.correctIndex], 'das Auto');
        expect(q.options, isNot(contains('der Wagen')));
        expect(q.options.toSet().length, 4);
      }
    });

    test('butuh minimal 4 jawaban berbeda', () {
      const words = [
        WordData(id: 1, indonesian: 'a', foreign: 'x'),
        WordData(id: 2, indonesian: 'b', foreign: 'y'),
        WordData(id: 3, indonesian: 'c', foreign: 'z'),
        WordData(id: 4, indonesian: 'd', foreign: 'X'),
      ];
      expect(
        const ChoiceBuilder().canBuild(words, Direction.idToForeign),
        isFalse,
      );
    });
  });

  group('Sesi', () {
    test('kata salah diulang di akhir, hanya percobaan pertama dihitung', () {
      final s = SessionState.start([1, 2, 3], withStudy: true);
      expect(s.phase, SessionPhase.study);
      s.startCards();
      s.record(AnswerResult.benar, promoted: true);
      s.record(AnswerResult.salah);
      s.record(AnswerResult.benar);
      expect(s.phase, SessionPhase.cards);
      expect(s.current!.wordId, 2);
      expect(s.current!.repeat, isTrue);
      s.record(AnswerResult.benar);
      expect(s.phase, SessionPhase.done);
      expect(s.outcomes[2]!.first, AnswerResult.salah);
      expect(s.missedWordIds, [2]);
      expect(s.outcomes[1]!.promoted, isTrue);
    });

    test('Kilat tidak mengulang kata', () {
      final s = SessionState.start([1], withStudy: false);
      s.record(AnswerResult.salah, repeatOnMiss: false);
      expect(s.phase, SessionPhase.done);
    });

    test('keadaan sesi tersimpan dan bisa dilanjutkan', () {
      final s = SessionState.start([5, 6], withStudy: false);
      s.record(AnswerResult.nyerah);
      final copy = SessionState.fromJson(s.toJson());
      expect(copy.position, 1);
      expect(copy.queue.length, 3);
      expect(copy.current!.wordId, 6);
      expect(copy.outcomes[5]!.first, AnswerResult.nyerah);
    });
  });

  group('Waktu belajar', () {
    test('berhenti dihitung setelah 60 detik tanpa aktivitas', () {
      var now = DateTime(2026, 12, 24, 10);
      final t = ActivityTracker(clock: () => now)..touch();
      now = now.add(const Duration(seconds: 20));
      t.touch();
      now = now.add(const Duration(minutes: 5));
      expect(t.takeMs(), 20000 + 60000);
    });

    test('aplikasi ke latar belakang tidak dihitung', () {
      var now = DateTime(2026, 12, 24, 10);
      final t = ActivityTracker(clock: () => now)..touch();
      now = now.add(const Duration(seconds: 10));
      t.pause();
      now = now.add(const Duration(minutes: 30));
      t.resume();
      now = now.add(const Duration(seconds: 5));
      expect(t.takeMs(), 15000);
    });
  });

  group('Cadangan', () {
    Map<String, Object?> valid() => {
      'format': backupFormatId,
      'version': 1,
      'data': {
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
        'sessions': [],
        'answerLogs': [],
        'statusLogs': [],
        'kilatRecords': [],
        'settings': [
          {'key': 'tema', 'value': 'gelap'},
        ],
      },
    };

    test('file valid lolos pemeriksaan', () {
      final c = const BackupValidator().validate(valid());
      expect(c.ok, isTrue);
      expect(c.counts['words'], 1);
    });

    test('format atau versi salah ditolak', () {
      expect(const BackupValidator().validate({'format': 'lain'}).ok, isFalse);
      final newer = valid()..['version'] = 99;
      expect(const BackupValidator().validate(newer).ok, isFalse);
    });

    test('kata tanpa pembelajaran ditolak', () {
      final bad = valid();
      ((bad['data']! as Map)['words'] as List).first['courseId'] = 9;
      expect(const BackupValidator().validate(bad).ok, isFalse);
    });

    test('tipe kolom salah ditolak', () {
      final bad = valid();
      ((bad['data']! as Map)['words'] as List).first['level'] = 'tinggi';
      expect(const BackupValidator().validate(bad).ok, isFalse);
    });
  });
}
