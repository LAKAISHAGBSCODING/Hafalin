import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/choice_builder.dart';
import '../../domain/models.dart';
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
    (list) => StagePlan.build(
      [for (final w in list) (w.id, w.fileOrder, w.memorized)],
      size,
      // Kata yang belum pernah hafal tidak punya tanggal terakhir diulas.
      lapsed: {
        for (final w in list)
          if (!w.memorized && w.lastReviewedAt != null) w.id,
      },
    ),
  );
});

/// Tiga langkah dalam satu tahap: kenali dulu, latih, lalu uji.
enum StageStep {
  kenali('Kenali', Icons.style_outlined),
  latih('Latih', Icons.grid_view_rounded),
  uji('Uji', Icons.edit_rounded);

  const StageStep(this.label, this.icon);
  final String label;
  final IconData icon;

  /// Penjelasan singkat langkah ini.
  String detail(StageState state) => switch (this) {
    StageStep.kenali => 'Kartu bolak-balik bebas, tanpa nilai',
    StageStep.latih => 'Pilih jawaban yang benar dari 4 pilihan',
    StageStep.uji =>
      state == StageState.done
          ? 'Ketik ulang semua kata tahap ini'
          : 'Ketik jawabannya. Yang benar masuk Sudah Hafal',
  };
}

/// Jalankan satu langkah tahap. Kenali dan Latih memakai kata yang belum
/// hafal (atau semua kata tahap kalau sudah hafal semua). Uji di tahap yang
/// sedang berjalan memakai Hafalin, di tahap selesai memakai latihan Ketik.
Future<void> startStageStep(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  StagePlan plan,
  Stage stage,
  StageStep step, {
  bool replace = false,
}) async {
  void open(String path, {Object? extra}) => replace
      ? context.pushReplacement(path, extra: extra)
      : context.push(path, extra: extra);
  final state = plan.stateOf(stage);
  if (state == StageState.locked) {
    showMessage(
      context,
      'Selesaikan Tahap ${plan.current?.number ?? stage.number - 1} dulu.',
    );
    return;
  }
  final focus = [
    ...(stage.unlearnedIds.isNotEmpty ? stage.unlearnedIds : stage.wordIds),
  ]..shuffle();
  final svc = ref.read(studyServiceProvider);
  int? id;
  switch (step) {
    case StageStep.kenali:
      // Kartu bebas: urut sesuai file supaya mudah diingat posisinya.
      open(
        '/kartu/$courseId',
        extra: (ids: stage.wordIds, stage: stage.number),
      );
      return;
    case StageStep.latih:
      final words = await ref.read(courseWordsProvider(courseId).future);
      if (!const ChoiceBuilder().canBuild(
        words.map((w) => w.data),
        Direction.idToForeign,
      )) {
        if (context.mounted) {
          showMessage(
            context,
            '4 Pilihan butuh minimal 4 jawaban berbeda di pembelajaran ini.',
          );
        }
        return;
      }
      id = await svc.startPractice(
        courseId: courseId,
        type: PracticeType.bebas,
        mode: CardMode.pilihan,
        direction: Direction.idToForeign,
        wordIds: focus,
        showReading: true,
        stage: stage.number,
      );
    case StageStep.uji:
      id = state == StageState.current
          ? await svc.startHafalin(
              courseId,
              count: stage.unlearnedIds.length,
              random: false,
              wordIds: stage.unlearnedIds,
            )
          : await svc.startPractice(
              courseId: courseId,
              type: PracticeType.bebas,
              mode: CardMode.ketik,
              direction: Direction.idToForeign,
              wordIds: [...stage.wordIds]..shuffle(),
              showReading: true,
              showExample: true,
            );
  }
  if (id != null && context.mounted) open('/sesi/$id');
}

/// Langkah berikutnya untuk tahap bernomor [number], dipanggil dari akhir
/// Kenali atau Latih. Halaman sekarang diganti dengan langkah itu.
Future<void> continueStage(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  int number,
  StageStep step,
) async {
  await ref.read(courseWordsProvider(courseId).future);
  final plan = ref.read(stagePlanProvider(courseId)).value;
  if (!context.mounted) return;
  final stage = plan?.stages.where((s) => s.number == number).firstOrNull;
  if (plan == null || stage == null) {
    context.pop();
    return;
  }
  await startStageStep(
    context,
    ref,
    courseId,
    plan,
    stage,
    step,
    replace: true,
  );
}

/// Lembar langkah satu tahap.
Future<void> showStageSheet(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  StagePlan plan,
  Stage stage,
) async {
  final state = plan.stateOf(stage);
  if (state == StageState.locked) {
    return startStageStep(context, ref, courseId, plan, stage, StageStep.uji);
  }
  final step = await showModalBottomSheet<StageStep>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) {
      final t = Theme.of(sheet).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s5,
            0,
            Dimens.s5,
            Dimens.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tahap ${stage.number}',
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                state == StageState.done
                    ? 'Sudah selesai. Ulangi langkah mana pun.'
                    : '${stage.memorized}/${stage.total} hafal. Urutan yang '
                          'disarankan: Kenali, Latih, lalu Uji.',
                style: t.bodySmall,
              ),
              const SizedBox(height: Dimens.s3),
              ListGroup(
                children: [
                  for (final s in StageStep.values)
                    ListGroupRow(
                      icon: s.icon,
                      title: '${s.index + 1}. ${s.label}',
                      subtitle: s.detail(state),
                      highlight: s == StageStep.uji,
                      onTap: () => Navigator.pop(sheet, s),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  if (step != null && context.mounted) {
    await startStageStep(context, ref, courseId, plan, stage, step);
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
                      onTap: () => showStageSheet(context, ref, courseId, p, s),
                    ),
                    const SizedBox(height: Dimens.s2),
                  ],
                  const SizedBox(height: Dimens.s4),
                  ListGroup(
                    children: [
                      ListGroupRow(
                        icon: Icons.school_outlined,
                        title: 'Hafalin pilih sendiri',
                        subtitle: 'Tentukan sendiri jumlah dan urutan kata',
                        onTap: p.allDone
                            ? null
                            : () => context.push('/hafalin/$courseId'),
                      ),
                      ListGroupRow(
                        icon: Icons.replay_outlined,
                        title: 'Ulas Ulang',
                        subtitle: due > 0
                            ? '$due kata waktunya diulas'
                            : 'Ulang kata yang sudah hafal',
                        action: 'Ulas',
                        onTap: p.stages.any((s) => s.memorized > 0)
                            ? () => context.push('/ulas/$courseId')
                            : null,
                      ),
                    ],
                  ),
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
      isScrollControlled: true,
      useSafeArea: true,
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
      child: SingleChildScrollView(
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
