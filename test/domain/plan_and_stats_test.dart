import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/reminder_plan.dart';
import 'package:hafalin/domain/stats_calc.dart';
import 'package:hafalin/domain/stubborn.dart';

void main() {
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

    test('kata tersulit', () {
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
  });

  group('Pengingat', () {
    test('7 hari ke depan, hanya hari yang ada ulasan', () {
      final now = DateTime(2026, 12, 24, 20);
      final slots = planReminders(
        nextReviews: [DateTime(2026, 12, 24), DateTime(2026, 12, 27)],
        now: now,
        hour: 19,
        minute: 0,
        weeks: 0,
      );
      // Hari ini jam 19.00 sudah lewat.
      expect(slots.first.at, DateTime(2026, 12, 25, 19));
      expect(slots.first.dueCount, 1);
      expect(slots.first.body, '1 kata waktunya diulas');
      expect(slots.last.at, DateTime(2026, 12, 30, 19));
      expect(slots.last.dueCount, 2);
      expect(slots.length, 6);
    });

    test('setelah 7 hari, pengingat jadi seminggu sekali', () {
      final slots = planReminders(
        nextReviews: [DateTime(2026, 12, 24)],
        now: DateTime(2026, 12, 24, 8),
        hour: 19,
        minute: 0,
      );
      expect(slots.length, 7 + 12);
      expect(slots[6].at, DateTime(2026, 12, 30, 19));
      expect(slots[7].at, DateTime(2027, 1, 6, 19));
      expect(slots[8].at, DateTime(2027, 1, 13, 19));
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
