import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/status_rules.dart';

void main() {
  const rules = StatusRules();
  final now = DateTime(2026, 12, 24, 10, 30);
  final today = DateTime(2026, 12, 24);

  StatusChange apply(
    WordProgress p, {
    AnswerContext context = AnswerContext.hafalin,
    CardMode mode = CardMode.ketik,
    Direction direction = Direction.idToForeign,
    bool firstAttempt = true,
    AnswerResult result = AnswerResult.benar,
    bool usedHint = false,
    int priorMisses = 0,
    DateTime? at,
  }) => rules.apply(
    progress: p,
    context: context,
    mode: mode,
    direction: direction,
    firstAttempt: firstAttempt,
    result: result,
    usedHint: usedHint,
    priorMisses: priorMisses,
    now: at ?? now,
  );

  WordProgress memorized(int level, DateTime next) => WordProgress(
    memorized: true,
    level: level,
    memorizedAt: DateTime(2026, 11, 1),
    nextReviewAt: next,
  );

  group('Naik ke Sudah Hafal', () {
    test('Ketik, Indonesia ke asing, benar pertama, tanpa Bantuan: naik ke '
        'level 1 dan diulas besok', () {
      final c = apply(const WordProgress());
      expect(c.event, StatusEvent.up);
      expect(c.progress.memorized, isTrue);
      expect(c.progress.level, 1);
      expect(c.progress.memorizedAt, now);
      expect(c.progress.nextReviewAt, DateTime(2026, 12, 25));
    });

    test('mode lain tidak menaikkan', () {
      for (final m in [
        CardMode.pilihan,
        CardMode.bolak,
        CardMode.dengar,
        CardMode.artikel,
      ]) {
        expect(apply(const WordProgress(), mode: m).event, StatusEvent.none);
      }
    });

    test('arah asing ke Indonesia tidak menaikkan', () {
      expect(
        apply(const WordProgress(), direction: Direction.foreignToId).event,
        StatusEvent.none,
      );
    });

    test('pakai Bantuan tidak menaikkan', () {
      expect(
        apply(const WordProgress(), usedHint: true).event,
        StatusEvent.none,
      );
    });

    test('pengulangan di akhir sesi tidak menaikkan', () {
      expect(
        apply(const WordProgress(), firstAttempt: false).event,
        StatusEvent.none,
      );
    });

    test('hampir lalu benar: status tidak berubah', () {
      final c = apply(const WordProgress(), result: AnswerResult.hampir);
      expect(c.event, StatusEvent.none);
      expect(c.progress, const WordProgress());
    });

    test('salah atau nyerah di Hafalin tidak mengubah apa pun', () {
      expect(
        apply(const WordProgress(), result: AnswerResult.salah).changed,
        isFalse,
      );
      expect(
        apply(const WordProgress(), result: AnswerResult.nyerah).changed,
        isFalse,
      );
    });

    test(
      'Latihan Bebas, Kata Bandel, dan kata baru Hari Ini boleh menaikkan',
      () {
        for (final ctx in [
          AnswerContext.bebas,
          AnswerContext.bandel,
          AnswerContext.todayNew,
        ]) {
          expect(
            apply(const WordProgress(), context: ctx).event,
            StatusEvent.up,
          );
        }
      },
    );

    test('latihan lain tidak mengubah status', () {
      for (final ctx in [
        AnswerContext.kilat,
        AnswerContext.artikel,
        AnswerContext.dengar,
      ]) {
        expect(apply(const WordProgress(), context: ctx).changed, isFalse);
      }
    });

    test('latihan tidak pernah menurunkan status', () {
      final p = memorized(3, today);
      for (final ctx in [
        AnswerContext.hafalin,
        AnswerContext.bebas,
        AnswerContext.bandel,
        AnswerContext.kilat,
        AnswerContext.artikel,
        AnswerContext.dengar,
      ]) {
        final c = apply(p, context: ctx, result: AnswerResult.salah);
        expect(c.event, StatusEvent.none);
        expect(c.progress, p);
      }
    });
  });

  group('Jadwal ulas', () {
    test('lulus ulasan yang sudah waktunya menaikkan level dan jarak', () {
      final expected = {1: 3, 2: 7, 3: 14, 4: 30};
      for (final e in expected.entries) {
        final c = apply(memorized(e.key, today), context: AnswerContext.ulas);
        expect(c.progress.level, e.key + 1);
        expect(c.progress.nextReviewAt, DateTime(2026, 12, 24 + e.value));
        expect(c.progress.lastReviewedAt, now);
        expect(c.progress.memorized, isTrue);
      }
    });

    test('level 5 yang lulus tetap diulas tiap 30 hari', () {
      final c = apply(memorized(5, today), context: AnswerContext.ulas);
      expect(c.progress.level, 5);
      expect(c.progress.nextReviewAt, DateTime(2027, 1, 23));
    });

    test('ulasan terlambat tetap dihitung sudah waktunya', () {
      final c = apply(
        memorized(2, DateTime(2026, 12, 10)),
        context: AnswerContext.ulas,
      );
      expect(c.progress.level, 3);
    });

    test('ulasan sebelum waktunya: hanya terakhir diulas yang berubah', () {
      final p = memorized(2, DateTime(2026, 12, 27));
      final c = apply(p, context: AnswerContext.ulas);
      expect(c.progress.level, 2);
      expect(c.progress.nextReviewAt, DateTime(2026, 12, 27));
      expect(c.progress.lastReviewedAt, now);
    });

    test('bagian ulasan Belajar Hari Ini memakai aturan yang sama', () {
      final c = apply(memorized(1, today), context: AnswerContext.todayReview);
      expect(c.progress.level, 2);
    });
  });

  group('Hasil Ulas Ulang', () {
    test('gagal ke-1 dan ke-2: tetap hafal, level tetap, diulas besok', () {
      for (final prior in [0, 1]) {
        for (final r in [
          (AnswerResult.salah, false),
          (AnswerResult.nyerah, false),
          (AnswerResult.benar, true),
        ]) {
          final c = apply(
            memorized(3, today),
            context: AnswerContext.ulas,
            result: r.$1,
            usedHint: r.$2,
            priorMisses: prior,
          );
          expect(c.event, StatusEvent.none);
          expect(c.chancesLeft, 2 - prior);
          expect(c.progress.memorized, isTrue);
          expect(c.progress.level, 3);
          expect(c.progress.nextReviewAt, DateTime(2026, 12, 25));
        }
      }
    });

    test('gagal ke-3 berturut-turut: kembali ke Belum Hafal, level 0', () {
      for (final r in [
        (AnswerResult.salah, false),
        (AnswerResult.nyerah, false),
        (AnswerResult.benar, true),
      ]) {
        final c = apply(
          memorized(3, today),
          context: AnswerContext.ulas,
          result: r.$1,
          usedHint: r.$2,
          priorMisses: 2,
        );
        expect(c.event, StatusEvent.down);
        expect(c.progress.memorized, isFalse);
        expect(c.progress.level, 0);
        expect(c.progress.nextReviewAt, isNull);
      }
    });

    test('hampir lalu benar: level tetap, jadwal jadi besok', () {
      final c = apply(
        memorized(3, today),
        context: AnswerContext.ulas,
        result: AnswerResult.hampir,
      );
      expect(c.event, StatusEvent.none);
      expect(c.progress.level, 3);
      expect(c.progress.memorized, isTrue);
      expect(c.progress.nextReviewAt, DateTime(2026, 12, 25));
    });

    test('pengulangan di akhir Ulas Ulang tidak mengubah apa pun', () {
      final p = memorized(3, today);
      final c = apply(
        p,
        context: AnswerContext.ulas,
        result: AnswerResult.salah,
        firstAttempt: false,
      );
      expect(c.progress, p);
    });

    test('tombol manual menurunkan status', () {
      final c = rules.demote(memorized(4, today), now);
      expect(c.event, StatusEvent.down);
      expect(c.progress.memorized, isFalse);
    });
  });

  group('isDue', () {
    test('jadwal hari ini sudah waktunya sejak tengah malam', () {
      expect(
        rules.isDue(memorized(1, today), DateTime(2026, 12, 24, 0, 1)),
        isTrue,
      );
      expect(rules.isDue(memorized(1, DateTime(2026, 12, 25)), now), isFalse);
      expect(rules.isDue(const WordProgress(), now), isFalse);
    });
  });
}
