import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/today_plan.dart';
import '../home/home_providers.dart';
import '../study/study_service.dart';

/// Belajar Hari Ini: ulasan dari semua pembelajaran (per pembelajaran),
/// lalu kata baru dari pembelajaran yang terakhir dibuka.
class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});

  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(refreshTickProvider.notifier).bump());
  }

  Future<void> _start(Future<int?> Function() start) async {
    setState(() => _busy = true);
    final id = await start();
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) {
      showMessage(context, 'Tidak ada kata untuk sesi ini.');
      ref.read(refreshTickProvider.notifier).bump();
      return;
    }
    context.pushReplacement('/sesi/$id');
  }

  Future<void> _forceNew() async {
    final service = ref.read(studyServiceProvider);
    final plan = await service.todayPlan(forceNew: true);
    await _start(() => service.startTodayNew(plan));
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(todayPlanProvider);
    final names = <int, String>{
      for (final s in ref.watch(courseSummariesProvider).value ?? const [])
        s.course.id: s.course.name,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Belajar Hari Ini')),
      body: AsyncView(
        value: plan,
        onRetry: () => ref.invalidate(todayPlanProvider),
        data: (p) => names.isEmpty
            ? EmptyView(
                icon: Icons.menu_book_outlined,
                title: 'Belum ada pembelajaran',
                message: 'Tambah pembelajaran dulu dari Beranda.',
                action: OutlinedButton(
                  onPressed: () => context.go('/beranda/tambah'),
                  child: const Text('Tambah Pembelajaran'),
                ),
              )
            : _Plan(plan: p, names: names),
      ),
      bottomNavigationBar: plan.value == null || names.isEmpty
          ? null
          : _Actions(
              plan: plan.value!,
              names: names,
              busy: _busy,
              onReview: () => _start(
                () => ref
                    .read(studyServiceProvider)
                    .startTodayReview(plan.value!),
              ),
              onNew: () => _start(
                () => ref.read(studyServiceProvider).startTodayNew(plan.value!),
              ),
              onForceNew: _forceNew,
            ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.plan, required this.names});
  final TodayPlan plan;
  final Map<int, String> names;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    if (plan.isDone && !plan.newSkippedForBacklog) {
      return EmptyView(
        icon: Icons.check_circle_outline,
        title: 'Selesai untuk hari ini',
        message:
            'Semua ulasan dan kata baru hari ini sudah beres. Kalau mau, '
            'lanjutkan dengan latihan.',
        action: plan.newCourseId == null
            ? null
            : OutlinedButton.icon(
                onPressed: () =>
                    context.go('/beranda/kursus/${plan.newCourseId}/latihan'),
                icon: const Icon(Icons.fitness_center_outlined),
                label: Text('Latihan ${names[plan.newCourseId] ?? ''}'),
              ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(Dimens.s5),
      children: [
        Text('1. Ulasan', style: t.titleMedium),
        const SizedBox(height: Dimens.s2),
        if (plan.totalDue == 0)
          Text('Tidak ada yang waktunya diulas.', style: t.bodyMedium)
        else ...[
          Text(
            '${plan.totalDue} kata waktunya diulas. Yang paling lama '
            'terlewat didahulukan, maksimal ${plan.reviewLimit} kata per sesi.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: Dimens.s2),
          for (final g in plan.reviewGroups)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimens.s1),
              child: Row(
                children: [
                  Icon(Icons.schedule, size: 18, color: c.textSecondary),
                  const SizedBox(width: Dimens.s2),
                  Expanded(
                    child: Text(names[g.courseId] ?? '', style: t.bodyLarge),
                  ),
                  Text('${g.wordIds.length}', style: t.titleSmall),
                ],
              ),
            ),
        ],
        const SizedBox(height: Dimens.s6),
        Text('2. Kata baru', style: t.titleMedium),
        const SizedBox(height: Dimens.s2),
        if (plan.newSkippedForBacklog)
          Text(
            'Ulasan menumpuk lebih dari ${TodayPlanner.backlogThreshold} '
            '(${plan.totalDue} kata), jadi kata baru dilewati dulu supaya '
            'ulasan tidak makin banyak. Kamu tetap boleh menambah sendiri.',
            style: t.bodyMedium,
          )
        else if (plan.newCount == 0)
          Text(
            plan.newCourseId == null
                ? 'Belum ada pembelajaran yang dibuka.'
                : 'Tidak ada kata baru lagi hari ini dari '
                      '${names[plan.newCourseId] ?? ''}.',
            style: t.bodyMedium,
          )
        else
          Text(
            '${plan.newCount} kata baru dari ${names[plan.newCourseId]}, '
            'lewat Layar Hafalan lalu Ketik.',
            style: t.bodyMedium,
          ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.plan,
    required this.names,
    required this.busy,
    required this.onReview,
    required this.onNew,
    required this.onForceNew,
  });

  final TodayPlan plan;
  final Map<int, String> names;
  final bool busy;
  final VoidCallback onReview;
  final VoidCallback onNew;
  final VoidCallback onForceNew;

  @override
  Widget build(BuildContext context) {
    final batch = plan.nextReviewBatch;
    Widget? primary;
    if (batch != null) {
      primary = FilledButton(
        onPressed: busy ? null : onReview,
        child: Text(
          'Mulai ulasan: ${names[batch.courseId] ?? ''} '
          '(${batch.wordIds.length})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else if (plan.newCount > 0) {
      primary = FilledButton(
        onPressed: busy ? null : onNew,
        child: Text('Mulai ${plan.newCount} kata baru'),
      );
    }
    if (primary == null && !plan.newSkippedForBacklog) return const SizedBox();
    return Glass(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(Dimens.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?primary,
              if (plan.newSkippedForBacklog)
                TextButton(
                  onPressed: busy ? null : onForceNew,
                  child: const Text('Tetap tambah kata baru'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
