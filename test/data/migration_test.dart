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

  test('skema 1 naik ke 2: kata dan progres tetap, Catatan kosong', () async {
    final dir = Directory.systemTemp.createTempSync('hafalin_migrasi');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/lama.sqlite');
    final now = DateTime(2026, 12, 24);

    // Skema 1 = skema 2 tanpa kolom note.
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
    await db.customStatement('ALTER TABLE words DROP COLUMN note');
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(() => db.close());
    final w = (await db.select(db.words).get()).single;
    expect(
      (w.foreign, w.mnemonic, w.memorized, w.level, w.note),
      ('das Auto', 'oto', true, 3, ''),
    );

    // Catatan bisa disimpan dan ikut cadangan.
    final repo = WordRepository(db);
    await repo.updateContent(
      w.id,
      const WordDraft(indonesian: 'mobil', foreign: 'das Auto', note: 'netral'),
    );
    final backup = BackupService(db);
    final check = backup.check(await backup.export(now));
    expect(check.error, isNull);
    await repo.delete(w.id);
    await backup.restore(check);
    expect((await db.select(db.words).get()).single.note, 'netral');
  });
}
