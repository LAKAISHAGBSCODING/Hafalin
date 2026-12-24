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
  });

  final int wordId;
  final DateTime at;
  final AnswerContext context;
  final CardMode mode;
  final bool firstAttempt;
  final AnswerResult result;
  final bool usedHint;
  final bool wasDue;
}

class StatusEntry {
  const StatusEntry(this.wordId, this.at, this.up);
  final int wordId;
  final DateTime at;
  final bool up;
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

  /// Daya ingat ditampilkan setelah minimal 10 ulasan.
  static const retentionMinReviews = 10;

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
}
