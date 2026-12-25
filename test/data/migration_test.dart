import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/backup_service.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/data/repositories.dart';
import 'package:hafalin/domain/import_parser.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final from in [1, 2, 3, 4]) {
    test('skema $from naik ke 5: kata dan progres tetap', () async {
      final dir = Directory.systemTemp.createTempSync('hafalin_migrasi');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/lama.sqlite');
      final now = DateTime(2026, 12, 24);

      // Buang kolom yang belum ada di skema lama.
      var db = AppDatabase(NativeDatabase(file));
      final course = await CourseRepository(db)
          .create(name: 'Jerman', language: 'de', now: now);
      await WordRepository(db).add(
        course,
        const WordDraft(
          indonesian: 'mobil',
          foreign: 'das Auto',
          mnemonic: 'oto',
        ),
      );
      await db.customStatement('UPDATE words SET memorized = 1, level = 3');
      await db.customStatement('ALTER TABLE words DROP COLUMN category');
      if (from < 4) {
        await db.customStatement('ALTER TABLE words DROP COLUMN starred');
        await db.customStatement(
          'ALTER TABLE answer_logs DROP COLUMN confused_with',
        );
      }
      if (from < 3) {
        await db.customStatement(
          'ALTER TABLE words DROP COLUMN example_meaning',
        );
      }
      if (from == 1) {
        await db.customStatement('ALTER TABLE words DROP COLUMN note');
      }
      await db.customStatement('PRAGMA user_version = $from');
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      addTearDown(() => db.close());
      final w = (await db.select(db.words).get()).single;
      expect(
        (
          w.foreign,
          w.mnemonic,
          w.memorized,
          w.level,
          w.note + w.exampleMeaning + w.category,
        ),
        ('das Auto', 'oto', true, 3, ''),
      );

      // Catatan bisa disimpan dan ikut cadangan.
      final repo = WordRepository(db);
      await repo.updateContent(
        w.id,
        const WordDraft(
          indonesian: 'mobil',
          foreign: 'das Auto',
          note: 'netral',
          exampleMeaning: 'arti',
          category: ' Kendaraan  umum ',
        ),
      );
      await repo.setStarred(w.id, true);
      final backup = BackupService(db);
      final check = backup.check(await backup.export(now));
      expect(check.error, isNull);
      await repo.delete(w.id);
      await backup.restore(check);
      final back = (await db.select(db.words).get()).single;
      expect(
        (back.note, back.exampleMeaning, back.starred, back.category),
        ('netral', 'arti', true, 'Kendaraan umum'),
      );
    });
  }
}
