import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/reminder_plan.dart';
import 'package:hafalin/domain/stats_calc.dart';
import 'package:hafalin/domain/stubborn.dart';
import 'package:hafalin/domain/today_plan.dart';

void main() {
  group('Belajar Hari Ini', () {
    const planner = TodayPlanner();

    test('ulasan dikelompokkan per pembelajaran, yang paling lama terlewat '
        'didahulukan', () {
      final plan = planner.build(
        due: [
          DueWord(1, 10, DateTime(2026, 12, 20)),
          DueWord(2, 20, DateTime(2026, 12, 18)),
          DueWord(3, 10, DateTime(2026, 12, 15)),
          DueWord(4, 20, DateTime(2026, 12, 22)),
        ],
        lastOpenedCourseId: 10,
        unlearnedInLastOpened: 50,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
      );
      expect(plan.reviewGroups.map((g) => g.courseId), [10, 20]);
      expect(plan.reviewGroups.first.wordIds, [3, 1]);
      expect(plan.reviewGroups.last.wordIds, [2, 4]);
      expect(plan.totalDue, 4);
      expect(plan.newCount, 5);
    });

    test('maksimal batas ulasan per sesi', () {
      final plan = planner.build(
        due: [
          for (var i = 0; i < 25; i++) DueWord(i, 1, DateTime(2026, 12, 1 + i)),
        ],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 0,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
      );
      expect(plan.nextReviewBatch!.wordIds.length, 20);
      expect(plan.nextReviewBatch!.wordIds.first, 0);
    });

    test('kata baru: kuota per hari dikurangi yang sudah dikenalkan', () {
      final plan = planner.build(
        due: const [],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 50,
        newPerDay: 5,
        newDoneToday: 3,
        reviewLimit: 20,
      );
      expect(plan.newCount, 2);
    });

    test('ulasan lebih dari 30: kata baru dilewati dan diberi tahu', () {
      final plan = planner.build(
        due: [
          for (var i = 0; i < 31; i++) DueWord(i, 1, DateTime(2026, 12, 1)),
        ],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 10,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
      );
      expect(plan.newCount, 0);
      expect(plan.newSkippedForBacklog, isTrue);

      final forced = planner.build(
        due: [
          for (var i = 0; i < 31; i++) DueWord(i, 1, DateTime(2026, 12, 1)),
        ],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 10,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
        forceNew: true,
      );
      expect(forced.newCount, 5);
    });

    test('tepat 30 ulasan: kata baru tetap ada', () {
      final plan = planner.build(
        due: [
          for (var i = 0; i < 30; i++) DueWord(i, 1, DateTime(2026, 12, 1)),
        ],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 10,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
      );
      expect(plan.newCount, 5);
    });

    test('semua selesai', () {
      final plan = planner.build(
        due: const [],
        lastOpenedCourseId: 1,
        unlearnedInLastOpened: 0,
        newPerDay: 5,
        newDoneToday: 0,
        reviewLimit: 20,
      );
      expect(plan.isDone, isTrue);
    });
  });

  group('Kata Bandel', () {
    const rule = StubbornRule();
    const b = AnswerResult.benar, s = AnswerResult.salah;
    const n = AnswerResult.nyerah, h = AnswerResult.hampir;

    test('salah minimal 3 dari 10 percobaan pertama terakhir', () {
      expect(rule.isStubborn([s, b, s, b, n]), isTrue);
      expect(rule.isStubborn([s, b, s, b, h, h]), isFalse);
    });

    test('kata keluar sendiri kalau salahnya sudah di luar 10 terakhir', () {
      expect(rule.isStubborn([b, b, b, b, b, b, b, b, b, b, s, s, s]), isFalse);
    });
  });

  group('Statistik', () {
    const calc = StatsCalc();

    List<DateTime> cards(DateTime day, int n) => [
      for (var i = 0; i < n; i++) day.add(Duration(minutes: i)),
    ];

    test('hari berturut-turut: minimal 5 kartu per hari', () {
      final now = DateTime(2026, 12, 24, 20);
      final times = [
        ...cards(DateTime(2026, 12, 21, 9), 5),
        ...cards(DateTime(2026, 12, 22, 9), 6),
        ...cards(DateTime(2026, 12, 23, 9), 4), // tidak cukup
        ...cards(DateTime(2026, 12, 24, 9), 5),
      ];
      final s = calc.streak(times, now);
      expect(s.current, 1);
      expect(s.best, 2);
    });

    test('hari ini yang belum terisi tidak memutus hitungan', () {
      final now = DateTime(2026, 12, 24, 8);
      final times = [
        ...cards(DateTime(2026, 12, 22, 9), 5),
        ...cards(DateTime(2026, 12, 23, 9), 5),
        ...cards(DateTime(2026, 12, 24, 7), 2),
      ];
      expect(calc.streak(times, now).current, 2);
    });

    test('pergantian hari: hitungan putus setelah harinya lewat', () {
      final times = [
        ...cards(DateTime(2026, 12, 22, 9), 5),
        ...cards(DateTime(2026, 12, 23, 9), 5),
      ];
      expect(calc.streak(times, DateTime(2026, 12, 24, 23, 59)).current, 2);
      expect(calc.streak(times, DateTime(2026, 12, 25, 0, 1)).current, 0);
    });

    test('pergantian hari dihitung memakai tanggal di HP', () {
      final times = [
        ...cards(DateTime(2026, 12, 23, 23, 57), 5), // 23.57-00.01
      ];
      final s = calc.streak(times, DateTime(2026, 12, 24, 1));
      // 3 kartu di tanggal 23, 2 kartu di tanggal 24: tidak ada hari yang
      // memenuhi syarat.
      expect(s.current, 0);
      expect(s.activeDays, isEmpty);
    });

    LogEntry log({
      required AnswerContext ctx,
      AnswerResult r = AnswerResult.benar,
      bool first = true,
      bool due = true,
      bool hint = false,
      CardMode mode = CardMode.ketik,
      int word = 1,
    }) => LogEntry(
      wordId: word,
      at: DateTime(2026, 12, 24),
      context: ctx,
      mode: mode,
      firstAttempt: first,
      result: r,
      usedHint: hint,
      wasDue: due,
    );

    test('daya ingat: hanya ulasan yang sudah waktunya, percobaan pertama', () {
      final logs = [
        for (var i = 0; i < 8; i++) log(ctx: AnswerContext.ulas),
        log(ctx: AnswerContext.todayReview, r: AnswerResult.salah),
        log(ctx: AnswerContext.ulas, hint: true),
        log(ctx: AnswerContext.ulas, due: false, r: AnswerResult.salah),
        log(ctx: AnswerContext.ulas, first: false, r: AnswerResult.salah),
        log(ctx: AnswerContext.hafalin, r: AnswerResult.salah),
      ];
      final r = calc.retention(logs);
      expect(r.total, 10);
      expect(r.passed, 8);
      expect(r.percent, 80);
    });

    test('ketepatan per mode tanpa Kartu Bolak-Balik', () {
      final logs = [
        log(ctx: AnswerContext.bebas),
        log(ctx: AnswerContext.bebas, r: AnswerResult.salah),
        log(ctx: AnswerContext.bebas, mode: CardMode.bolak),
        log(ctx: AnswerContext.kilat, mode: CardMode.pilihan),
      ];
      final acc = calc.accuracyByMode(logs);
      expect(acc[CardMode.ketik]!.percent, 50);
      expect(acc[CardMode.pilihan]!.percent, 100);
      expect(acc.containsKey(CardMode.bolak), isFalse);
    });

    test('perkembangan hafalan dari riwayat status', () {
      final series = calc.memorizedSeries(
        [
          StatusEntry(1, DateTime(2026, 12, 20, 10), true),
          StatusEntry(2, DateTime(2026, 12, 22, 10), true),
          StatusEntry(1, DateTime(2026, 12, 23, 10), false),
        ],
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 24),
      );
      expect(series.map((p) => p.count), [1, 2, 1, 1]);
    });

    test('ulasan 7 hari: yang terlewat masuk hari ini', () {
      final now = DateTime(2026, 12, 24, 10);
      final u = calc.upcoming([
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 30),
        DateTime(2026, 12, 31),
      ], now);
      expect(u, [2, 1, 0, 0, 0, 0, 1]);
    });

    test('sebaran level dan kata tersulit', () {
      expect(
        calc.levelDistribution([
          (memorized: false, level: 0),
          (memorized: true, level: 1),
          (memorized: true, level: 5),
          (memorized: true, level: 5),
        ]),
        [1, 1, 0, 0, 0, 2],
      );
      final hard = calc.hardestWords([
        log(ctx: AnswerContext.bebas, word: 1, r: AnswerResult.salah),
        log(ctx: AnswerContext.bebas, word: 1, r: AnswerResult.nyerah),
        log(ctx: AnswerContext.bebas, word: 2, r: AnswerResult.salah),
        log(
          ctx: AnswerContext.bebas,
          word: 3,
          mode: CardMode.bolak,
          r: AnswerResult.salah,
        ),
      ]);
      expect(hard.map((h) => h.wordId), [1, 2]);
    });

    test('ringkasan hari ini', () {
      final now = DateTime(2026, 12, 24, 15);
      final t = calc.today(
        [
          LogEntry(
            wordId: 1,
            at: DateTime(2026, 12, 24, 9),
            context: AnswerContext.hafalin,
            mode: CardMode.ketik,
            firstAttempt: true,
            result: AnswerResult.benar,
            usedHint: false,
            activeMs: 30000,
          ),
          LogEntry(
            wordId: 2,
            at: DateTime(2026, 12, 23, 9),
            context: AnswerContext.hafalin,
            mode: CardMode.ketik,
            firstAttempt: true,
            result: AnswerResult.benar,
            usedHint: false,
            activeMs: 30000,
          ),
        ],
        [StatusEntry(1, DateTime(2026, 12, 24, 9), true)],
        now,
      );
      expect(t.cards, 1);
      expect(t.newMemorized, 1);
      expect(t.activeMs, 30000);
    });
  });

  group('Pengingat', () {
    test('7 hari ke depan, hanya hari yang ada ulasan', () {
      final now = DateTime(2026, 12, 24, 20);
      final slots = planReminders(
        nextReviews: [DateTime(2026, 12, 24), DateTime(2026, 12, 27)],
        now: now,
        hour: 19,
        minute: 0,
      );
      // Hari ini jam 19.00 sudah lewat.
      expect(slots.first.at, DateTime(2026, 12, 25, 19));
      expect(slots.first.dueCount, 1);
      expect(slots.first.body, '1 kata waktunya diulas');
      expect(slots.last.at, DateTime(2026, 12, 30, 19));
      expect(slots.last.dueCount, 2);
      expect(slots.length, 6);
    });

    test('tidak ada ulasan: tidak ada pengingat', () {
      expect(
        planReminders(
          nextReviews: const [],
          now: DateTime(2026, 12, 24),
          hour: 19,
          minute: 0,
        ),
        isEmpty,
      );
    });
  });
}
