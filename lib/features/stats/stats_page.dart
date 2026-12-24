import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/stats_calc.dart';
import '../home/home_providers.dart';
import 'stats_providers.dart';

/// Statistik: satu kolom dengan jarak lega.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            Dimens.s5,
            Dimens.s5,
            Dimens.s5,
            MediaQuery.paddingOf(context).bottom + Dimens.s6,
          ),
          children: [
            Text('Statistik', style: t.headlineMedium),
            const SizedBox(height: Dimens.s4),
            const _Filters(),
            const SizedBox(height: Dimens.s6),
            stats.when(
              loading: () => const SizedBox(height: 240, child: LoadingView()),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(statsProvider),
              ),
              data: (s) => _Body(s),
            ),
          ],
        ),
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(statsFilterProvider);
    final courses = ref.watch(courseSummariesProvider).value ?? const [];
    final notifier = ref.read(statsFilterProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int?>(
          initialValue: courses.any((c) => c.course.id == f.courseId)
              ? f.courseId
              : null,
          decoration: const InputDecoration(labelText: 'Pembelajaran'),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Semua pembelajaran'),
            ),
            for (final c in courses)
              DropdownMenuItem<int?>(
                value: c.course.id,
                child: Text(c.course.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) =>
              notifier.set(StatsFilter(courseId: v, range: f.range)),
        ),
        const SizedBox(height: Dimens.s3),
        SegmentedButton<StatsRange>(
          showSelectedIcon: false,
          segments: [
            for (final r in StatsRange.values)
              ButtonSegment(value: r, label: Text(r.label)),
          ],
          selected: {f.range},
          onSelectionChanged: (v) =>
              notifier.set(StatsFilter(courseId: f.courseId, range: v.first)),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.note});
  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleMedium),
          if (note != null) ...[
            const SizedBox(height: Dimens.s1),
            Text(note!, style: t.bodySmall),
          ],
          const SizedBox(height: Dimens.s3),
          child,
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.s);
  final StatsData s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final minutes = (s.today.activeMs / 60000).round();
    final hasMemorized = s.series.any((p) => p.count > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Hari ini
        _Section(
          title: 'Hari ini',
          child: Wrap(
            spacing: Dimens.s8,
            runSpacing: Dimens.s3,
            children: [
              _Figure(value: '${s.today.cards}', label: 'kartu dijawab'),
              _Figure(
                value: '${s.today.newMemorized}',
                label: 'kata baru hafal',
              ),
              _Figure(value: '$minutes mnt', label: 'waktu belajar'),
            ],
          ),
        ),
        // 2. Hari berturut-turut
        _Section(
          title: 'Hari berturut-turut',
          note:
              'Satu hari dihitung kalau minimal '
              '${StatsCalc.streakMinCards} kartu dijawab.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Dimens.s8,
                runSpacing: Dimens.s3,
                children: [
                  _Figure(value: '${s.streak.current} hari', label: 'sekarang'),
                  _Figure(value: '${s.streak.best} hari', label: 'rekor'),
                ],
              ),
              const SizedBox(height: Dimens.s4),
              _MonthCalendar(active: s.streak.activeDays, now: s.now),
            ],
          ),
        ),
        // 3. Perkembangan hafalan
        _Section(
          title: 'Perkembangan hafalan',
          note: 'Jumlah kata berstatus Sudah Hafal.',
          child: hasMemorized
              ? _GrowthChart(series: s.series)
              : Text(
                  'Hafalkan kata pertamamu untuk melihat grafik ini.',
                  style: t.bodyMedium,
                ),
        ),
        // 4. Daya ingat
        _Section(
          title: 'Daya ingat',
          child: s.retention.total < StatsCalc.retentionMinReviews
              ? Text(
                  'Selesaikan ${StatsCalc.retentionMinReviews} ulasan untuk '
                  'melihat daya ingat (sekarang ${s.retention.total}).',
                  style: t.bodyMedium,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.retention.percent}%',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: c.text,
                      ),
                    ),
                    Text(
                      'Dari ${s.retention.total} ulasan yang sudah waktunya, '
                      '${s.retention.passed} kamu jawab benar tanpa bantuan. '
                      'Inilah ukuran seberapa awet hafalanmu.',
                      style: t.bodyMedium,
                    ),
                  ],
                ),
        ),
        // 5. Ketepatan per latihan
        _Section(
          title: 'Ketepatan per latihan',
          note: 'Benar pada percobaan pertama. Kartu Bolak-Balik tidak dihitung.',
          child: s.accuracy.isEmpty
              ? Text(
                  'Jawab beberapa kartu untuk melihat ketepatan.',
                  style: t.bodyMedium,
                )
              : Column(
                  children: [
                    for (final e in s.accuracy.entries)
                      _BarRow(
                        label: e.key.label,
                        value: e.value.value,
                        trailing: '${e.value.percent}% · ${e.value.total}',
                      ),
                  ],
                ),
        ),
        // 6. Ulasan 7 hari ke depan
        _Section(
          title: 'Ulasan 7 hari ke depan',
          note: 'Yang terlewat masuk ke hari ini.',
          child: s.upcoming.every((v) => v == 0)
              ? Text('Belum ada ulasan terjadwal.', style: t.bodyMedium)
              : _UpcomingChart(counts: s.upcoming, now: s.now),
        ),
        // 7. Sebaran level
        _Section(
          title: 'Sebaran level',
          child: Builder(
            builder: (context) {
              final max = s.levels.fold<int>(0, (a, b) => a > b ? a : b);
              return Column(
                children: [
                  for (var i = 0; i < s.levels.length; i++)
                    _BarRow(
                      label: i == 0 ? 'Belum Hafal' : 'Level $i',
                      value: max == 0 ? 0 : s.levels[i] / max,
                      trailing: '${s.levels[i]}',
                      muted: i == 0,
                    ),
                ],
              );
            },
          ),
        ),
        // 8. Kata tersulit
        _Section(
          title: 'Kata tersulit',
          child: s.hardest.isEmpty
              ? Text(
                  'Belum ada kata yang salah di rentang ini.',
                  style: t.bodyMedium,
                )
              : _Hardest(s: s),
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: t.headlineMedium),
        Text(label, style: t.bodySmall),
      ],
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.trailing,
    this.muted = false,
  });

  final String label;
  final double value;
  final String trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimens.s1),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: t.bodyMedium, maxLines: 2),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value.clamp(0, 1),
                minHeight: 8,
                color: muted ? c.textSecondary : c.primary,
                backgroundColor: c.border,
              ),
            ),
          ),
          const SizedBox(width: Dimens.s3),
          SizedBox(
            width: 72,
            child: Text(
              trailing,
              textAlign: TextAlign.end,
              style: t.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({required this.active, required this.now});
  final Set<String> active;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final first = DateTime(now.year, now.month, 1);
    final days = DateTime(now.year, now.month + 1, 0).day;
    final offset = first.weekday - 1; // Senin = 0
    const names = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(DateFormat('MMMM yyyy', 'id').format(now), style: t.labelMedium),
        const SizedBox(height: Dimens.s2),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: Dimens.s1,
          crossAxisSpacing: Dimens.s1,
          children: [
            for (final n in names)
              Center(child: Text(n, style: t.bodySmall)),
            for (var i = 0; i < offset; i++) const SizedBox(),
            for (var d = 1; d <= days; d++)
              Builder(
                builder: (_) {
                  final date = DateTime(now.year, now.month, d);
                  final on = active.contains(dayKey(date));
                  final isToday = d == now.day;
                  return Semantics(
                    label:
                        '$d ${on ? 'belajar' : 'tidak belajar'}'
                        '${isToday ? ', hari ini' : ''}',
                    excludeSemantics: true,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? c.primary : null,
                        border: isToday
                            ? Border.all(color: c.primary, width: 1.5)
                            : null,
                      ),
                      child: Text(
                        '$d',
                        style: TextStyle(
                          fontSize: 13,
                          color: on ? c.onPrimary : c.textSecondary,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _GrowthChart extends StatelessWidget {
  const _GrowthChart({required this.series});
  final List<({DateTime day, int count})> series;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxY = series.map((p) => p.count).fold<int>(0, (a, b) => a > b ? a : b);
    final fmt = DateFormat('d MMM', 'id');
    final labelStyle = TextStyle(fontSize: 12, color: c.textSecondary);
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: (maxY + 1).toDouble(),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: c.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, meta) => v == v.roundToDouble()
                    ? Text('${v.toInt()}', style: labelStyle)
                    : const SizedBox(),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: (series.length / 4).clamp(1, 1000).toDouble(),
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= series.length) return const SizedBox();
                  return Text(fmt.format(series[i].day), style: labelStyle);
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.text,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${fmt.format(series[s.x.toInt()].day)}\n'
                    '${s.y.toInt()} kata hafal',
                    TextStyle(color: c.background, fontSize: 13),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < series.length; i++)
                  FlSpot(i.toDouble(), series[i].count.toDouble()),
              ],
              color: c.primary,
              barWidth: 2.5,
              isCurved: false,
              dotData: FlDotData(show: series.length <= 31),
              belowBarData: BarAreaData(
                show: true,
                color: c.primary.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingChart extends StatelessWidget {
  const _UpcomingChart({required this.counts, required this.now});
  final List<int> counts;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxY = counts.fold<int>(0, (a, b) => a > b ? a : b);
    final short = DateFormat('E', 'id');
    final long = DateFormat('EEEE, d MMM', 'id');
    final labelStyle = TextStyle(fontSize: 12, color: c.textSecondary);
    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          maxY: (maxY + 1).toDouble(),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: c.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, meta) => v == v.roundToDouble()
                    ? Text('${v.toInt()}', style: labelStyle)
                    : const SizedBox(),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt() == 0
                      ? 'Hari ini'
                      : short.format(addDays(now, v.toInt())),
                  style: labelStyle,
                ),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => c.text,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${long.format(addDays(now, group.x))}\n'
                '${rod.toY.toInt()} kata',
                TextStyle(color: c.background, fontSize: 13),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < counts.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: counts[i].toDouble(),
                    color: c.primary,
                    width: 18,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Hardest extends StatelessWidget {
  const _Hardest({required this.s});
  final StatsData s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final byCourse = groupBy(
      s.hardest.where((h) => s.words[h.wordId] != null),
      (HardWord h) => s.words[h.wordId]!.courseId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final h in s.hardest)
          if (s.words[h.wordId] != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimens.s1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${s.words[h.wordId]!.indonesian} – '
                      '${s.words[h.wordId]!.foreign}',
                      style: t.bodyLarge,
                    ),
                  ),
                  Icon(Icons.cancel_outlined, size: 16, color: c.error),
                  const SizedBox(width: Dimens.s1),
                  Text('${h.misses} dari ${h.total}', style: t.bodySmall),
                ],
              ),
            ),
        const SizedBox(height: Dimens.s3),
        for (final e in byCourse.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.s2),
            child: OutlinedButton.icon(
              onPressed: () => context.push(
                '/latihan/${e.key}/${PracticeType.bebas.id}',
                extra: [for (final h in e.value) h.wordId],
              ),
              icon: const Icon(Icons.fitness_center_outlined),
              label: Text(
                byCourse.length == 1
                    ? 'Latih Sekarang'
                    : 'Latih Sekarang (${e.value.length} kata)',
              ),
            ),
          ),
      ],
    );
  }
}
