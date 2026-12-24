import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/models.dart';
import '../../domain/reminder_plan.dart';
import '../../domain/session_engine.dart';
import '../../domain/status_rules.dart';
import '../../domain/stubborn.dart';
import '../../domain/today_plan.dart';

enum ReviewOrder {
  due('Waktunya diulas'),
  oldest('Paling lama belum diulas'),
  random('Acak');

  const ReviewOrder(this.label);
  final String label;
}

/// Logika aplikasi: memulai sesi, mencatat jawaban, dan menyusun Belajar
/// Hari Ini. Aturan murni ada di folder domain.
class StudyService {
  StudyService(this.ref);
  final Ref ref;

  static const rules = StatusRules();

  CourseRepository get _courses => ref.read(courseRepoProvider);
  WordRepository get _words => ref.read(wordRepoProvider);
  SessionRepository get _sessions => ref.read(sessionRepoProvider);
  LogRepository get _logs => ref.read(logRepoProvider);
  DateTime get _now => ref.read(clockProvider)();

  Future<int> _create({
    required int? courseId,
    required SessionKind kind,
    required CardMode mode,
    required Direction direction,
    required SessionOptions options,
    required List<int> wordIds,
    required bool withStudy,
  }) => _sessions.create(
    courseId: courseId,
    kind: kind,
    mode: mode,
    direction: direction,
    options: options,
    state: SessionState.start(wordIds, withStudy: withStudy),
    now: _now,
  );

  /// Hafalin: kata dari Belum Hafal, acak atau urut file. Kalau sisa kata
  /// lebih sedikit, pakai semua yang ada. Urutan kartu selalu diacak saat
  /// kartu dimulai.
  Future<int?> startHafalin(
    int courseId, {
    required int count,
    required bool random,
    List<int>? wordIds,
    bool showReading = false,
    bool showExample = false,
  }) async {
    final ids =
        wordIds ?? await _words.pickUnlearned(courseId, count, random: random);
    if (ids.isEmpty) return null;
    return _create(
      courseId: courseId,
      kind: SessionKind.hafalin,
      mode: CardMode.ketik,
      direction: Direction.idToForeign,
      options: SessionOptions(
        context: AnswerContext.hafalin,
        showReading: showReading,
        showExample: showExample,
      ),
      wordIds: ids,
      withStudy: true,
    );
  }

  /// Kumpulan kata untuk Ulas Ulang: yang waktunya diulas; kalau belum ada,
  /// semua kata Sudah Hafal (ulasan lebih awal).
  Future<({List<Word> words, bool early})> reviewPool(int courseId) async {
    final all = await _words.memorized(courseId: courseId);
    final now = _now;
    final due = all.where((w) => rules.isDue(w.progress, now)).toList();
    return due.isNotEmpty
        ? (words: due, early: false)
        : (words: all, early: true);
  }

  Future<int?> startReview(
    int courseId, {
    int? count,
    ReviewOrder order = ReviewOrder.due,
    Random? rng,
  }) async {
    final pool = (await reviewPool(courseId)).words;
    final sorted = [...pool];
    switch (order) {
      case ReviewOrder.due:
        sorted.sort((a, b) => a.nextReviewAt!.compareTo(b.nextReviewAt!));
      case ReviewOrder.oldest:
        DateTime key(Word w) =>
            w.lastReviewedAt ?? w.memorizedAt ?? DateTime(0);
        sorted.sort((a, b) => key(a).compareTo(key(b)));
      case ReviewOrder.random:
        sorted.shuffle(rng ?? Random());
    }
    final ids = sorted.take(count ?? sorted.length).map((w) => w.id).toList();
    if (ids.isEmpty) return null;
    return _create(
      courseId: courseId,
      kind: SessionKind.ulas,
      mode: CardMode.ketik,
      direction: Direction.idToForeign,
      options: const SessionOptions(context: AnswerContext.ulas),
      wordIds: ids,
      withStudy: false,
    );
  }

  // ---------------------------------------------------------------- Hari ini

  Future<TodayPlan> todayPlan({bool forceNew = false}) async {
    final now = _now;
    final settings = await ref.read(settingsProvider.future);
    final due = await _words.due(now);
    final last = await _courses.lastOpened();
    final unlearned = last == null ? 0 : await _words.unlearnedCount(last.id);
    final doneToday = await _logs.newIntroducedToday(now);
    return const TodayPlanner().build(
      due: due,
      lastOpenedCourseId: last?.id,
      unlearnedInLastOpened: unlearned,
      newPerDay: settings.newPerDay,
      newDoneToday: doneToday,
      reviewLimit: settings.reviewLimit,
      forceNew: forceNew,
    );
  }

  Future<int?> startTodayReview(TodayPlan plan) async {
    final batch = plan.nextReviewBatch;
    if (batch == null) return null;
    return _create(
      courseId: batch.courseId,
      kind: SessionKind.today,
      mode: CardMode.ketik,
      direction: Direction.idToForeign,
      options: const SessionOptions(context: AnswerContext.todayReview),
      wordIds: batch.wordIds,
      withStudy: false,
    );
  }

  Future<int?> startTodayNew(TodayPlan plan, {int? count}) async {
    final courseId = plan.newCourseId;
    final n = count ?? plan.newCount;
    if (courseId == null || n <= 0) return null;
    final ids = await _words.pickUnlearned(courseId, n, random: false);
    if (ids.isEmpty) return null;
    return _create(
      courseId: courseId,
      kind: SessionKind.today,
      mode: CardMode.ketik,
      direction: Direction.idToForeign,
      options: const SessionOptions(context: AnswerContext.todayNew),
      wordIds: ids,
      withStudy: true,
    );
  }

  // ----------------------------------------------------------------- Latihan

  /// Kata Bandel di sebuah pembelajaran.
  Future<List<int>> stubbornWords(int courseId) async {
    final recent = await _logs.recentFirstAttempts(
      courseId,
      perWord: StubbornRule.window,
    );
    const rule = StubbornRule();
    return [
      for (final e in recent.entries)
        if (rule.isStubborn(e.value)) e.key,
    ];
  }

  Future<int?> startPractice({
    required int courseId,
    required PracticeType type,
    required CardMode mode,
    required Direction direction,
    required List<int> wordIds,
    bool showReading = false,
    bool showExample = false,
  }) async {
    if (wordIds.isEmpty) return null;
    final context = switch (type) {
      PracticeType.kilat => AnswerContext.kilat,
      PracticeType.artikel => AnswerContext.artikel,
      PracticeType.dengar => AnswerContext.dengar,
      PracticeType.bandel => AnswerContext.bandel,
      PracticeType.bebas => AnswerContext.bebas,
    };
    return _create(
      courseId: courseId,
      kind: SessionKind.latihan,
      mode: mode,
      direction: direction,
      options: SessionOptions(
        context: context,
        practice: type,
        showReading: showReading,
        showExample: showExample,
      ),
      wordIds: wordIds,
      withStudy: false,
    );
  }

  // ----------------------------------------------------------------- Jawaban

  /// Catat satu jawaban akhir: terapkan aturan status, simpan progres dan
  /// riwayat. Mengembalikan perubahan status.
  Future<StatusChange> recordAnswer({
    required StudySession session,
    required Word word,
    required SessionOptions options,
    required CardMode mode,
    required Direction direction,
    required bool firstAttempt,
    required AnswerResult result,
    required bool usedHint,
    required int activeMs,
  }) async {
    final now = _now;
    final before = word.progress;
    final wasDue = options.context.isReview && rules.isDue(before, now);
    final change = rules.apply(
      progress: before,
      context: options.context,
      mode: mode,
      direction: direction,
      firstAttempt: firstAttempt,
      result: result,
      usedHint: usedHint,
      now: now,
    );
    final db = ref.read(databaseProvider);
    await db.transaction(() async {
      await _logs.addAnswer(
        wordId: word.id,
        courseId: word.courseId,
        sessionId: session.id,
        at: now,
        context: options.context,
        mode: mode,
        direction: direction,
        firstAttempt: firstAttempt,
        result: result,
        usedHint: usedHint,
        wasDue: wasDue,
        activeMs: activeMs,
      );
      if (change.progress != before) {
        await _words.saveProgress(word.id, change.progress);
      }
      if (change.changed) {
        await _logs.addStatus(
          wordId: word.id,
          courseId: word.courseId,
          at: now,
          up: change.event == StatusEvent.up,
        );
      }
    });
    return change;
  }

  /// Tombol manual Kembalikan ke Belum Hafal.
  Future<void> demoteManually(Word word) async {
    final now = _now;
    final change = rules.demote(word.progress, now);
    if (!change.changed) return;
    final db = ref.read(databaseProvider);
    await db.transaction(() async {
      await _words.saveProgress(word.id, change.progress);
      await _logs.addStatus(
        wordId: word.id,
        courseId: word.courseId,
        at: now,
        up: false,
      );
    });
  }

  /// Dipanggil setiap sesi selesai.
  Future<void> afterSessionFinished() async {
    ref.read(refreshTickProvider.notifier).bump();
    await refreshReminders();
  }

  /// Perbarui jadwal pengingat 7 hari ke depan.
  Future<void> refreshReminders() async {
    final settings = await ref.read(settingsProvider.future);
    final notif = ref.read(notificationProvider);
    if (!settings.reminderOn) {
      await notif.cancelAll();
      return;
    }
    final memorized = await _words.memorized();
    final slots = planReminders(
      nextReviews: [
        for (final w in memorized)
          if (w.nextReviewAt != null) w.nextReviewAt!,
      ],
      now: _now,
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );
    await notif.reschedule(slots);
  }
}

final studyServiceProvider = Provider((ref) => StudyService(ref));
