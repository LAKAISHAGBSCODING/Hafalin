import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/stages.dart';
import '../course/course_providers.dart';
import '../study/study_service.dart';

/// Tahap belajar satu pembelajaran, dihitung dari daftar kata dan ukuran
/// tahap di Pengaturan.
final stagePlanProvider = Provider.family<AsyncValue<StagePlan>, int>((
  ref,
  courseId,
) {
  final words = ref.watch(courseWordsProvider(courseId));
  final size = ref.watch(settingsProvider).value?.stageSize ?? 20;
  return words.whenData(
    (list) => StagePlan.build([
      for (final w in list) (w.id, w.fileOrder, w.memorized),
    ], size),
  );
});

/// Mulai tahap: kata yang belum hafal di tahap itu, lewat Layar Hafalan lalu
/// Ketik. Tahap yang sudah selesai diulang sebagai latihan.
Future<void> openStage(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  StagePlan plan,
  Stage stage,
) async {
  switch (plan.stateOf(stage)) {
    case StageState.locked:
      showMessage(
        context,
        'Selesaikan Tahap ${plan.current?.number ?? stage.number - 1} dulu.',
      );
    case StageState.done:
      context.push('/latihan/$courseId/bebas', extra: stage.wordIds);
    case StageState.current:
      final id = await ref
          .read(studyServiceProvider)
          .startHafalin(
            courseId,
            count: stage.unlearnedIds.length,
            random: false,
            wordIds: stage.unlearnedIds,
          );
      if (id != null && context.mounted) context.push('/sesi/$id');
  }
}

class StagePage extends ConsumerWidget {
  const StagePage({super.key, required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(stagePlanProvider(courseId));
    final due = ref.watch(courseDueProvider(courseId));
    final size = ref.watch(settingsProvider).value?.stageSize ?? 20;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tahap Belajar'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s3),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: Dimens.s3),
              ),
              onPressed: () => showStageSizeSheet(context),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text('$size kata/tahap'),
            ),
          ),
        ],
      ),
      body: AsyncView(
        value: plan,
        data: (p) => p.stages.isEmpty
            ? const EmptyView(
                icon: Icons.post_add_outlined,
                title: 'Belum ada kata',
                message: 'Tambahkan kata dulu lewat Kelola Kata.',
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  Dimens.s5,
                  Dimens.s2,
                  Dimens.s5,
                  MediaQuery.paddingOf(context).bottom + Dimens.s8,
                ),
                children: [
                  Text(
                    p.allDone
                        ? 'Semua tahap selesai. Tahap mana pun bisa diulang.'
                        : 'Selesaikan satu tahap untuk membuka tahap '
                              'berikutnya. Tidak ada batas harian.',
                    style: t.bodyMedium?.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                  if (due > 0) ...[
                    const SizedBox(height: Dimens.s4),
                    ListGroup(
                      children: [
                        ListGroupRow(
                          icon: Icons.replay_outlined,
                          title: '$due kata waktunya diulas',
                          subtitle: 'Ulas dulu supaya hafalan lama tidak lupa',
                          action: 'Ulas',
                          highlight: true,
                          onTap: () => context.push('/ulas/$courseId'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: Dimens.s4),
                  for (final s in p.stages) ...[
                    _StageTile(
                      stage: s,
                      state: p.stateOf(s),
                      onTap: () => openStage(context, ref, courseId, p, s),
                    ),
                    const SizedBox(height: Dimens.s2),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Pilih jumlah kata per tahap. Sama dengan Pengaturan → Tahap Belajar.
Future<void> showStageSizeSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => const _StageSizeSheet(),
    );

class _StageSizeSheet extends ConsumerWidget {
  const _StageSizeSheet();

  static const _options = [5, 10, 15, 20, 25, 30, 40, 50];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(settingsProvider).value?.stageSize ?? 20;
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Dimens.s5, 0, Dimens.s5, Dimens.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kata per tahap',
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: Dimens.s1),
            Text(
              'Kata yang sudah hafal tetap hafal. Hanya pembagian tahapnya '
              'yang berubah.',
              style: t.bodySmall,
            ),
            const SizedBox(height: Dimens.s4),
            Wrap(
              spacing: Dimens.s2,
              runSpacing: Dimens.s2,
              children: [
                for (final n in _options)
                  ChoiceChip(
                    label: Text('$n'),
                    selected: n == size,
                    showCheckmark: false,
                    onSelected: (_) => ref
                        .read(settingsProvider.notifier)
                        .set(AppSettingsData.keyStageSize, '$n'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StageTile extends StatelessWidget {
  const _StageTile({
    required this.stage,
    required this.state,
    required this.onTap,
  });
  final Stage stage;
  final StageState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final current = state == StageState.current;
    final locked = state == StageState.locked;
    final done = state == StageState.done;
    return Opacity(
      opacity: locked ? 0.55 : 1,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.cardRadius - 4),
          side: BorderSide(
            color: current ? c.primary : c.border,
            width: current ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s3),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? c.success
                        : current
                        ? c.primary
                        : c.textSecondary.withValues(alpha: 0.15),
                  ),
                  child: done
                      ? Icon(Icons.check_rounded, color: c.surface)
                      : locked
                      ? Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: c.textSecondary,
                        )
                      : Text(
                          '${stage.number}',
                          style: TextStyle(
                            color: c.onPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                ),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tahap ${stage.number}',
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: stage.progress,
                          minHeight: 6,
                          color: done ? c.success : c.primary,
                          backgroundColor: c.border,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${stage.memorized}/${stage.total} hafal',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!locked) ...[
                  const SizedBox(width: Dimens.s3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimens.s3 + 2,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: current
                          ? c.primary
                          : c.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      current
                          ? (stage.memorized == 0 ? 'Mulai' : 'Lanjut')
                          : 'Ulang',
                      style: TextStyle(
                        color: current ? c.onPrimary : c.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
