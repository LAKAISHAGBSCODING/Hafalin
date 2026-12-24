import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/session_engine.dart';
import 'package:hafalin/domain/status_rules.dart';
import 'package:hafalin/features/study/study_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late ProviderContainer c;
  var now = DateTime(2026, 12, 24, 10);

  setUp(() {
    now = DateTime(2026, 12, 24, 10);
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
      ],
    );
  });

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<int> seedCourse({int words = 6}) async {
    final id = await c
        .read(courseRepoProvider)
        .create(name: 'Jerman', language: 'de', now: now);
    await c.read(wordRepoProvider).addAll(id, [
      for (var i = 0; i < words; i++)
        WordDraft(indonesian: 'kata$i', foreign: 'das Wort$i'),
    ]);
    return id;
  }

  Future<StatusChange> answer(
    int sessionId,
    int wordId, {
    AnswerResult result = AnswerResult.benar,
    bool first = true,
    bool hint = false,
  }) async {
    final s = (await c.read(sessionRepoProvider).get(sessionId))!;
    final w = (await c.read(wordRepoProvider).get(wordId))!;
    final opts = SessionOptions.fromJson(
      (jsonDecode(s.options) as Map).cast<String, Object?>(),
    );
    return c
        .read(studyServiceProvider)
        .recordAnswer(
          session: s,
          word: w,
          options: opts,
          mode: CardMode.ketik,
          direction: Direction.idToForeign,
          firstAttempt: first,
          result: result,
          usedHint: hint,
          activeMs: 1000,
        );
  }

  test('alur Hafalin lalu Ulas Ulang sampai kembali ke Belum Hafal', () async {
    final courseId = await seedCourse();
    final service = c.read(studyServiceProvider);

    final sid = (await service.startHafalin(
      courseId,
      count: 5,
      random: false,
    ))!;
    final s = (await c.read(sessionRepoProvider).get(sid))!;
    expect(s.kind, 'hafalin');
    final words = await c.read(wordRepoProvider).byCourse(courseId);
    final w = words.first;

    final up = await answer(sid, w.id);
    expect(up.event, StatusEvent.up);
    var row = (await c.read(wordRepoProvider).get(w.id))!;
    expect(row.memorized, isTrue);
    expect(row.level, 1);
    expect(row.nextReviewAt, DateTime(2026, 12, 25));

    // Besok: waktunya diulas.
    now = DateTime(2026, 12, 25, 9);
    final due = await c.read(wordRepoProvider).due(now);
    expect(due.map((d) => d.wordId), [w.id]);
    final rid = (await service.startReview(courseId))!;
    await answer(rid, w.id);
    row = (await c.read(wordRepoProvider).get(w.id))!;
    expect(row.level, 2);
    expect(row.nextReviewAt, DateTime(2026, 12, 28));

    // Salah dua kali: tetap hafal. Benar sesudahnya mengulang kesempatan.
    Future<StatusChange> review(int day, AnswerResult result) async {
      now = DateTime(2026, 12, day, 9);
      final id = (await service.startReview(courseId))!;
      return answer(id, w.id, result: result);
    }

    expect((await review(28, AnswerResult.salah)).chancesLeft, 2);
    expect((await review(29, AnswerResult.nyerah)).chancesLeft, 1);
    row = (await c.read(wordRepoProvider).get(w.id))!;
    expect(row.memorized, isTrue);
    expect(row.level, 2);
    expect(row.nextReviewAt, DateTime(2026, 12, 30));
    expect((await review(30, AnswerResult.benar)).chancesLeft, isNull);

    // Salah tiga kali berturut-turut: kembali ke Belum Hafal.
    expect((await review(37, AnswerResult.salah)).chancesLeft, 2);
    expect((await review(38, AnswerResult.salah)).chancesLeft, 1);
    final down = await review(39, AnswerResult.salah);
    expect(down.event, StatusEvent.down);
    row = (await c.read(wordRepoProvider).get(w.id))!;
    expect(row.memorized, isFalse);
    expect(row.level, 0);

    final statuses = await c.read(logRepoProvider).statuses();
    expect(statuses.map((s) => s.up), [true, false]);
    final logs = await c.read(logRepoProvider).answers();
    expect(logs.length, 8);
    expect(logs[1].wasDue, isTrue);
  });

  test(
    'menghapus pembelajaran ikut menghapus kata, sesi, dan riwayat',
    () async {
      final courseId = await seedCourse();
      final service = c.read(studyServiceProvider);
      final sid = (await service.startHafalin(
        courseId,
        count: 2,
        random: false,
      ))!;
      final w = (await c.read(wordRepoProvider).byCourse(courseId)).first;
      await answer(sid, w.id);

      await c.read(courseRepoProvider).delete(courseId);
      expect(await db.select(db.words).get(), isEmpty);
      expect(await db.select(db.studySessions).get(), isEmpty);
      expect(await db.select(db.answerLogs).get(), isEmpty);
      expect(await db.select(db.statusLogs).get(), isEmpty);
    },
  );

  test('menambah file ke pembelajaran lama tidak menghapus progres', () async {
    final courseId = await seedCourse(words: 2);
    final service = c.read(studyServiceProvider);
    final sid = (await service.startHafalin(
      courseId,
      count: 1,
      random: false,
    ))!;
    final w = (await c.read(wordRepoProvider).byCourse(courseId)).first;
    await answer(sid, w.id);

    await c.read(wordRepoProvider).addAll(courseId, const [
      WordDraft(indonesian: 'baru', foreign: 'neu'),
    ]);
    final rows = await c.read(wordRepoProvider).byCourse(courseId);
    expect(rows.length, 3);
    expect(rows.first.memorized, isTrue);
    expect(rows.last.fileOrder, 3);
  });

  test('Kata Bandel dari riwayat percobaan pertama', () async {
    final courseId = await seedCourse(words: 2);
    final service = c.read(studyServiceProvider);
    final w = (await c.read(wordRepoProvider).byCourse(courseId)).first;
    for (var i = 0; i < 3; i++) {
      final sid = (await service.startHafalin(
        courseId,
        count: 1,
        random: false,
        wordIds: [w.id],
      ))!;
      await answer(sid, w.id, result: AnswerResult.salah);
      // Pengulangan di akhir sesi tidak ikut dihitung.
      await answer(sid, w.id, first: false);
    }
    expect(await service.stubbornWords(courseId), [w.id]);
  });

  test(
    'cadangan bisa dipulihkan utuh, dan file rusak tidak mengubah data',
    () async {
      final courseId = await seedCourse(words: 3);
      final service = c.read(studyServiceProvider);
      final sid = (await service.startHafalin(
        courseId,
        count: 3,
        random: false,
      ))!;
      final w = (await c.read(wordRepoProvider).byCourse(courseId)).first;
      await answer(sid, w.id);
      await c.read(settingsRepoProvider).set('tema', 'gelap');

      final backup = c.read(backupServiceProvider);
      final json = await backup.export(now);

      // File rusak: data tetap.
      expect(backup.check('{bukan json').ok, isFalse);
      expect((await db.select(db.words).get()).length, 3);

      // Ubah data lalu pulihkan.
      await c.read(courseRepoProvider).delete(courseId);
      await c.read(settingsRepoProvider).set('tema', 'terang');
      final check = backup.check(json);
      expect(check.ok, isTrue);
      await backup.restore(check);

      final words = await db.select(db.words).get();
      expect(words.length, 3);
      expect(words.firstWhere((x) => x.id == w.id).memorized, isTrue);
      expect((await db.select(db.answerLogs).get()).length, 1);
      expect((await c.read(settingsRepoProvider).all())['tema'], 'gelap');
    },
  );

  test('sesi aktif lama ditinggal saat sesi baru dimulai', () async {
    final courseId = await seedCourse();
    final service = c.read(studyServiceProvider);
    final a = (await service.startHafalin(courseId, count: 2, random: false))!;
    final b = (await service.startHafalin(courseId, count: 2, random: false))!;
    expect((await c.read(sessionRepoProvider).get(a))!.status, 'ditinggal');
    expect((await c.read(sessionRepoProvider).get(b))!.status, 'aktif');
  });

  test(
    'latihan tidak membuang Hafalin, Kilat tidak bisa dilanjutkan',
    () async {
      final courseId = await seedCourse();
      final service = c.read(studyServiceProvider);
      final sessions = c.read(sessionRepoProvider);
      final ids = [
        for (final w in await c.read(wordRepoProvider).byCourse(courseId)) w.id,
      ];
      Future<int?> practice(PracticeType type) => service.startPractice(
        courseId: courseId,
        type: type,
        mode: CardMode.pilihan,
        direction: Direction.idToForeign,
        wordIds: ids,
      );
      final hafalin = await service.startHafalin(
        courseId,
        count: 2,
        random: false,
      );
      final bebas = await practice(PracticeType.bebas);
      await practice(PracticeType.kilat);
      final active = await sessions.watchActive(courseId).first;
      expect(active.map((s) => s.id).toSet(), {hafalin, bebas});
    },
  );

  test('impor memperbarui isi kata tanpa mengubah progres', () async {
    final courseId = await seedCourse(words: 2);
    final repo = c.read(wordRepoProvider);
    final w = (await repo.byCourse(courseId)).first;
    await repo.saveProgress(
      w.id,
      WordProgress(memorized: true, level: 3, memorizedAt: now),
    );
    final p = const ImportParser().parse([
      ImportColumns.all,
      [w.indonesian, w.foreign, '', '', '', '', 'catatan baru'],
      ['baru', 'das Neue', '', '', '', ''],
    ], existing: await repo.existingPairs(courseId));
    await repo.applyImport(courseId, p.ready, p.updates);
    final after = (await repo.get(w.id))!;
    expect(
      (after.note, after.memorized, after.level),
      ('catatan baru', true, 3),
    );
    expect((await repo.byCourse(courseId)).length, 3);
  });

  test('rekor Kilat per pembelajaran', () async {
    final courseId = await seedCourse();
    final repo = c.read(courseRepoProvider);
    expect(await repo.saveKilatScore(courseId, 7, now), isTrue);
    expect(await repo.saveKilatScore(courseId, 5, now), isFalse);
    expect((await repo.kilatRecord(courseId))!.bestScore, 7);
  });
}
