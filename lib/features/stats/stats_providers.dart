import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/database.dart';
import '../../domain/dates.dart';
import '../../domain/stats_calc.dart';

enum StatsRange {
  d7('7 hari', 7),
  d30('30 hari', 30),
  all('Semua', null);

  const StatsRange(this.label, this.days);
  final String label;
  final int? days;
}

class StatsFilter {
  const StatsFilter({this.courseId, this.range = StatsRange.d7});
  final int? courseId;
  final StatsRange range;

  @override
  bool operator ==(Object other) =>
      other is StatsFilter &&
      other.courseId == courseId &&
      other.range == range;

  @override
  int get hashCode => Object.hash(courseId, range);
}

class StatsData {
  const StatsData({
    required this.memorized,
    required this.total,
    required this.series,
    required this.retention,
    required this.hardest,
    required this.words,
  });

  final int memorized;
  final int total;
  final List<({DateTime day, int count})> series;
  final Ratio retention;
  final List<HardWord> hardest;
  final Map<int, Word> words;
}

final statsFilterProvider = NotifierProvider<StatsFilterNotifier, StatsFilter>(
  StatsFilterNotifier.new,
);

class StatsFilterNotifier extends Notifier<StatsFilter> {
  @override
  StatsFilter build() => const StatsFilter();
  void set(StatsFilter f) => state = f;
}

final statsProvider = FutureProvider.autoDispose<StatsData>((ref) async {
  ref.watch(refreshTickProvider);
  final f = ref.watch(statsFilterProvider);
  final now = ref.read(clockProvider)();
  final logs = ref.read(logRepoProvider);
  final wordsRepo = ref.read(wordRepoProvider);
  const calc = StatsCalc();

  final all = await logs.answers(courseId: f.courseId);
  final statuses = await logs.statuses(courseId: f.courseId);
  final since = f.range.days == null
      ? null
      : addDays(startOfDay(now), -(f.range.days! - 1));
  final ranged = since == null
      ? all
      : all.where((l) => !l.at.isBefore(since)).toList();

  final counts = await wordsRepo.counts(courseId: f.courseId);

  // Rentang grafik perkembangan: dari riwayat pertama kalau "Semua".
  DateTime from;
  if (since != null) {
    from = since;
  } else {
    final firstAt = [
      if (statuses.isNotEmpty) statuses.first.at,
      if (all.isNotEmpty) all.first.at,
    ];
    from = firstAt.isEmpty
        ? now
        : firstAt.reduce((a, b) => a.isBefore(b) ? a : b);
  }

  final hardest = calc.hardestWords(ranged);
  final hardRows = await wordsRepo.byIds([for (final h in hardest) h.wordId]);

  return StatsData(
    memorized: counts.memorized,
    total: counts.total,
    series: calc.memorizedSeries(statuses, from, now),
    retention: calc.retention(ranged),
    hardest: hardest,
    words: {for (final w in hardRows) w.id: w},
  );
});
