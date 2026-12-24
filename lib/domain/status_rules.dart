import 'dates.dart';
import 'models.dart';

/// Jarak ulas per level (bagian 7).
const reviewIntervalDays = <int, int>{1: 1, 2: 3, 3: 7, 4: 14, 5: 30};
const maxLevel = 5;

/// Kata Sudah Hafal baru keluar setelah gagal diulas sebanyak ini
/// berturut-turut.
const reviewChances = 3;

enum StatusEvent { none, up, down }

class StatusChange {
  const StatusChange(this.progress, this.event, {this.chancesLeft});
  final WordProgress progress;
  final StatusEvent event;

  /// Sisa kesempatan setelah gagal diulas tapi masih Sudah Hafal.
  final int? chancesLeft;

  bool get changed => event != StatusEvent.none;
}

/// Aturan status hafal (bagian 7) dan efek "hampir" (bagian 8.6), ditulis
/// terpisah dari UI supaya bisa dites.
class StatusRules {
  const StatusRules();

  /// Kata sudah waktunya diulas kalau jadwalnya tidak setelah [now].
  bool isDue(WordProgress p, DateTime now) =>
      p.memorized && p.nextReviewAt != null && !p.nextReviewAt!.isAfter(now);

  DateTime scheduleFor(int level, DateTime now) =>
      addDays(startOfDay(now), reviewIntervalDays[level]!);

  /// Terapkan satu jawaban akhir pada progres kata.
  ///
  /// [firstAttempt] false untuk pengulangan di akhir sesi; pengulangan
  /// hanya latihan dan tidak mengubah apa pun. [priorMisses] adalah jumlah
  /// gagal ulas berturut-turut sebelum jawaban ini.
  StatusChange apply({
    required WordProgress progress,
    required AnswerContext context,
    required CardMode mode,
    required Direction direction,
    required bool firstAttempt,
    required AnswerResult result,
    required bool usedHint,
    required DateTime now,
    int priorMisses = 0,
  }) {
    final none = StatusChange(progress, StatusEvent.none);
    if (!firstAttempt) return none;

    if (context.isReview) {
      return _review(progress, result, usedHint, now, priorMisses);
    }

    if (context.canPromote) {
      final eligible =
          !progress.memorized &&
          mode == CardMode.ketik &&
          direction == Direction.idToForeign &&
          result == AnswerResult.benar &&
          !usedHint;
      if (!eligible) return none;
      return StatusChange(
        progress.copyWith(
          memorized: true,
          level: 1,
          memorizedAt: () => now,
          nextReviewAt: () => scheduleFor(1, now),
        ),
        StatusEvent.up,
      );
    }

    // Latihan lain tidak mengubah status.
    return none;
  }

  StatusChange _review(
    WordProgress p,
    AnswerResult result,
    bool usedHint,
    DateTime now,
    int priorMisses,
  ) {
    if (!p.memorized) return StatusChange(p, StatusEvent.none);

    if (isReviewMiss(result, usedHint: usedHint)) {
      final left = reviewChances - priorMisses - 1;
      if (left <= 0) return demote(p, now);
      // Masih ada kesempatan: tetap hafal, level tetap, diulas lagi besok.
      return StatusChange(
        p.copyWith(
          lastReviewedAt: () => now,
          nextReviewAt: () => addDays(startOfDay(now), 1),
        ),
        StatusEvent.none,
        chancesLeft: left,
      );
    }

    if (result == AnswerResult.hampir) {
      // Status tidak berubah, jadwal ulas menjadi besok.
      return StatusChange(
        p.copyWith(
          lastReviewedAt: () => now,
          nextReviewAt: () => addDays(startOfDay(now), 1),
        ),
        StatusEvent.none,
      );
    }

    // Benar tanpa Bantuan.
    if (!isDue(p, now)) {
      // Ulasan sebelum waktunya: hanya memperbarui terakhir diulas.
      return StatusChange(
        p.copyWith(lastReviewedAt: () => now),
        StatusEvent.none,
      );
    }
    final next = p.level >= maxLevel ? maxLevel : p.level + 1;
    return StatusChange(
      p.copyWith(
        level: next,
        lastReviewedAt: () => now,
        nextReviewAt: () => scheduleFor(next, now),
      ),
      StatusEvent.none,
    );
  }

  /// Gagal diulas: salah, Nyerah, atau pakai Bantuan.
  static bool isReviewMiss(AnswerResult result, {required bool usedHint}) =>
      usedHint || result == AnswerResult.salah || result == AnswerResult.nyerah;

  /// Kembali ke Belum Hafal (kesempatan ulas habis atau tombol manual).
  StatusChange demote(WordProgress p, DateTime now) {
    if (!p.memorized) return StatusChange(p, StatusEvent.none);
    return StatusChange(WordProgress(lastReviewedAt: now), StatusEvent.down);
  }
}
