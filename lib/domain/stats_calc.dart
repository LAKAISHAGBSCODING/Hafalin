import 'dates.dart';
import 'models.dart';

/// Satu baris riwayat jawaban yang dibutuhkan statistik.
class LogEntry {
  const LogEntry({
    required this.wordId,
    required this.at,
    required this.context,
    required this.mode,
    required this.firstAttempt,
    required this.result,
    required this.usedHint,
    this.wasDue = false,
    this.activeMs = 0,
  });

  final int wordId;
  final DateTime at;
  final AnswerContext context;
  final CardMode mode;
  final bool firstAttempt;
  final AnswerResult result;
  final bool usedHint;
  final bool wasDue;
  final int activeMs;
}

class StatusEntry {
  const StatusEntry(this.wordId, this.at, this.up);
  final int wordId;
  final DateTime at;
  final bool up;
}

class Streak {
  const Streak(this.current, this.best, this.activeDays);
  final int current;
  final int best;

  /// Hari (kunci yyyy-mm-dd) yang memenuhi syarat.
  final Set<String> activeDays;
}

class Ratio {
  const Ratio(this.passed, this.total);
  final int passed;
  final int total;
  double get value => total == 0 ? 0 : passed / total;
  int get percent => (value * 100).round();
}

class HardWord {
  const HardWord(this.wordId, this.misses, this.total);
  final int wordId;
  final int misses;
  final int total;
}

/// Perhitungan statistik (halaman G). Semua dari riwayat asli.
class StatsCalc {
  const StatsCalc();

  /// Satu hari dihitung kalau minimal 5 kartu dijawab.
  static const streakMinCards = 5;

  /// Daya ingat ditampilkan setelah minimal 10 ulasan.
  static const retentionMinReviews = 10;

  Streak streak(Iterable<DateTime> answerTimes, DateTime now) {
    final perDay = <String, int>{};
    for (final t in answerTimes) {
      final k = dayKey(t);
      perDay[k] = (perDay[k] ?? 0) + 1;
    }
    final active = {
      for (final e in perDay.entries)
        if (e.value >= streakMinCards) e.key,
    };

    // Hari ini yang belum terisi tidak memutus hitungan sebelum harinya
    // lewat: mulai dari kemarin kalau hari ini belum memenuhi syarat.
    var cursor = startOfDay(now);
    if (!active.contains(dayKey(cursor))) cursor = addDays(cursor, -1);
    var current = 0;
    while (active.contains(dayKey(cursor))) {
      current++;
      cursor = addDays(cursor, -1);
    }

    final days = active.map(DateTime.parse).toList()..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && daysBetween(prev, d) == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return Streak(current, best < current ? current : best, active);
  }

  /// Daya ingat: persentase ulasan yang memang sudah waktunya dan lulus
  /// (benar tanpa Bantuan) pada percobaan pertama.
  Ratio retention(Iterable<LogEntry> logs) {
    var passed = 0, total = 0;
    for (final l in logs) {
      if (!l.context.isReview || !l.firstAttempt || !l.wasDue) continue;
      total++;
      if (l.result == AnswerResult.benar && !l.usedHint) passed++;
    }
    return Ratio(passed, total);
  }

  /// Ketepatan per mode: benar pada percobaan pertama. Kartu Bolak-Balik
  /// tidak dihitung.
  Map<CardMode, Ratio> accuracyByMode(Iterable<LogEntry> logs) {
    final ok = <CardMode, int>{}, all = <CardMode, int>{};
    for (final l in logs) {
      if (!l.firstAttempt || l.mode.selfGraded) continue;
      all[l.mode] = (all[l.mode] ?? 0) + 1;
      if (l.result == AnswerResult.benar && !l.usedHint) {
        ok[l.mode] = (ok[l.mode] ?? 0) + 1;
      }
    }
    return {
      for (final m in CardMode.values)
        if (all.containsKey(m)) m: Ratio(ok[m] ?? 0, all[m]!),
    };
  }

  /// Jumlah kata Sudah Hafal di akhir tiap hari, dari [from] sampai [to].
  List<({DateTime day, int count})> memorizedSeries(
    Iterable<StatusEntry> statusLogs,
    DateTime from,
    DateTime to,
  ) {
    final sorted = [...statusLogs]..sort((a, b) => a.at.compareTo(b.at));
    final out = <({DateTime day, int count})>[];
    var i = 0, count = 0;
    var day = startOfDay(from);
    final last = startOfDay(to);
    while (!day.isAfter(last)) {
      final end = addDays(day, 1);
      while (i < sorted.length && sorted[i].at.isBefore(end)) {
        count += sorted[i].up ? 1 : -1;
        i++;
      }
      out.add((day: day, count: count < 0 ? 0 : count));
      day = end;
    }
    return out;
  }

  /// Ulasan 7 hari ke depan. Yang terlewat masuk ke hari ini.
  List<int> upcoming(Iterable<DateTime> nextReviews, DateTime now) {
    final out = List<int>.filled(7, 0);
    final today = startOfDay(now);
    for (final r in nextReviews) {
      final d = daysBetween(today, r);
      final idx = d < 0 ? 0 : d;
      if (idx < 7) out[idx]++;
    }
    return out;
  }

  /// Sebaran: indeks 0 = Belum Hafal, 1-5 = level.
  List<int> levelDistribution(Iterable<({bool memorized, int level})> words) {
    final out = List<int>.filled(6, 0);
    for (final w in words) {
      if (!w.memorized) {
        out[0]++;
      } else {
        out[w.level.clamp(1, 5)]++;
      }
    }
    return out;
  }

  /// 10 kata tersulit: paling sering salah/nyerah, lalu rasio terbesar.
  List<HardWord> hardestWords(Iterable<LogEntry> logs, {int limit = 10}) {
    final miss = <int, int>{}, total = <int, int>{};
    for (final l in logs) {
      if (l.mode.selfGraded) continue;
      total[l.wordId] = (total[l.wordId] ?? 0) + 1;
      if (l.result.isMiss) miss[l.wordId] = (miss[l.wordId] ?? 0) + 1;
    }
    final list =
        [for (final e in miss.entries) HardWord(e.key, e.value, total[e.key]!)]
          ..sort((a, b) {
            final c = b.misses.compareTo(a.misses);
            if (c != 0) return c;
            return (b.misses / b.total).compareTo(a.misses / a.total);
          });
    return list.take(limit).toList();
  }

  /// Ringkasan hari ini.
  ({int cards, int newMemorized, int activeMs}) today(
    Iterable<LogEntry> logs,
    Iterable<StatusEntry> statusLogs,
    DateTime now,
  ) {
    var cards = 0, ms = 0;
    for (final l in logs) {
      if (sameDay(l.at, now)) {
        cards++;
        ms += l.activeMs;
      }
    }
    final ups = <int>{
      for (final s in statusLogs)
        if (s.up && sameDay(s.at, now)) s.wordId,
    };
    return (cards: cards, newMemorized: ups.length, activeMs: ms);
  }
}
