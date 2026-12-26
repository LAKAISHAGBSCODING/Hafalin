import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/backup_service.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/data/repositories.dart';
import 'package:hafalin/domain/conversation.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final from in [1, 2, 3, 4, 5, 6]) {
    test('skema $from naik ke 7: kata dan progres tetap', () async {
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
      await db.customStatement('DROP TABLE conversations');
      if (from == 6) {
        await GrammarRepository(db).addAll(course, const [
          GrammarDraft(title: 'Lama', explanation: 'isi'),
        ]);
        for (final col in ['level', 'category', 'questions']) {
          await db.customStatement(
            'ALTER TABLE grammar_topics DROP COLUMN $col',
          );
        }
      } else {
        await db.customStatement('DROP TABLE grammar_topics');
      }
      if (from < 5) {
        await db.customStatement('ALTER TABLE words DROP COLUMN category');
      }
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
      const topic = GrammarDraft(
        title: 'Akkusativ',
        explanation: 'der jadi **den**',
        level: 'A1',
        category: 'Kasus',
        examples: [
          GrammarExample('Ich trinke den Kaffee.', 'Saya minum kopi.'),
        ],
        questions: [
          GrammarQuestion(
            question: 'Er kauft ___ Tisch.',
            options: ['der', 'den'],
            answer: 'den',
            reason: 'objek',
          ),
        ],
      );
      final grammar = GrammarRepository(db);
      if (from == 6) {
        final old = (await grammar.byCourse(course)).single;
        expect(old.draft.explanation, 'isi');
        await grammar.delete(old.id);
      }
      await grammar.addAll(course, const [topic]);
      const talk = ConversationDraft(
        title: 'Memesan kopi',
        situation: 'Di kafe',
        level: 'A1',
        category: 'Makan',
        lines: [ConversationLine('Lena', 'Einen **Kaffee**, bitte.', 'Kopi.')],
      );
      final talks = ConversationRepository(db);
      await talks.addAll(course, const [talk]);
      final backup = BackupService(db);
      final check = backup.check(await backup.export(now));
      expect(check.error, isNull);
      await repo.delete(w.id);
      await grammar.delete((await grammar.byCourse(course)).single.id);
      await talks.delete((await talks.byCourse(course)).single.id);
      await backup.restore(check);
      final back = (await db.select(db.words).get()).single;
      expect(
        (back.note, back.exampleMeaning, back.starred, back.category),
        ('netral', 'arti', true, 'Kendaraan umum'),
      );
      expect((await grammar.byCourse(course)).single.draft.sameAs(topic), true);
      expect((await talks.byCourse(course)).single.draft.sameAs(talk), true);

      // Menghapus pembelajaran ikut menghapus grammarnya.
      await CourseRepository(db).delete(course);
      expect(await db.select(db.grammarTopics).get(), isEmpty);
      expect(await db.select(db.conversations).get(), isEmpty);
    });
  }
}
