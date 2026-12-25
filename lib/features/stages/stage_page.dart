import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/ai_prompt.dart';
import '../../domain/categories.dart';
import '../../domain/choice_builder.dart';
import '../../domain/models.dart';
import '../../domain/stages.dart';
import '../course/course_providers.dart';
import '../study/study_service.dart';

/// Kategori dan bagiannya di satu pembelajaran, dihitung dari daftar kata dan
/// jumlah kata per bagian di Pengaturan.
final stagePlanProvider = Provider.family<AsyncValue<StagePlan>, int>((
  ref,
  courseId,
) {
  final words = ref.watch(courseWordsProvider(courseId));
  final settings = ref.watch(settingsProvider).value;
  final size = settings?.stageSize ?? 20;
  return words.whenData(
    (list) => StagePlan.build(
      [for (final w in list) (w.id, w.fileOrder, w.memorized)],
      size,
      categories: {for (final w in list) w.id: w.category},
      focus: settings?.focusOf(courseId),
      // Kata yang belum pernah hafal tidak punya tanggal terakhir diulas.
      lapsed: {
        for (final w in list)
          if (!w.memorized && w.lastReviewedAt != null) w.id,
      },
    ),
  );
});

/// Tiga langkah dalam satu bagian: kenali dulu, latih, lalu uji.
enum StageStep {
  kenali('Kenali', Icons.style_rounded, HafalinColors.tilePurple),
  latih('Latih', Icons.grid_view_rounded, HafalinColors.tileBlue),
  uji('Uji', Icons.edit_rounded, HafalinColors.tileGreen);

  const StageStep(this.label, this.icon, this.color);
  final String label;
  final Color color;
  final IconData icon;

  /// Penjelasan singkat langkah ini.
  String detail(StageState state) => switch (this) {
    StageStep.kenali => 'Kartu bolak-balik bebas, tanpa nilai',
    StageStep.latih => 'Pilih jawaban yang benar dari 4 pilihan',
    StageStep.uji =>
      state == StageState.done
          ? 'Ketik ulang semua kata di sini'
          : 'Ketik jawabannya. Yang benar masuk Sudah Hafal',
  };
}

/// Jalankan satu langkah belajar. Kenali dan Latih memakai kata yang belum
/// hafal (atau semua kata bagian itu kalau sudah hafal semua). Uji di bagian yang
/// belum selesai memakai Hafalin, di bagian selesai memakai latihan Ketik.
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
      'Selesaikan Bagian '
      '${plan.categoryOf(stage).current?.number ?? stage.number - 1} dulu.',
    );
    return;
  }
  // Diingat supaya Menu Pembelajaran melanjutkan kategori ini.
  if (plan.focus != stage.category) {
    await ref
        .read(settingsProvider.notifier)
        .set(AppSettingsData.keyFocus(courseId), stage.category);
    if (!context.mounted) return;
  }
  final focus = [
    ...(stage.unlearnedIds.isNotEmpty ? stage.unlearnedIds : stage.wordIds),
  ]..shuffle();
  final svc = ref.read(studyServiceProvider);
  int? id;
  switch (step) {
    case StageStep.kenali:
      // Kartu bebas: urut sesuai file supaya mudah diingat posisinya.
      open('/kartu/$courseId', extra: (ids: stage.wordIds, stage: stage));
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
        category: stage.category,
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

/// Langkah berikutnya untuk bagian [number] di [category], dipanggil dari akhir
/// Kenali atau Latih. Halaman sekarang diganti dengan langkah itu.
Future<void> continueStage(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  String category,
  int number,
  StageStep step,
) async {
  await ref.read(courseWordsProvider(courseId).future);
  final plan = ref.read(stagePlanProvider(courseId)).value;
  if (!context.mounted) return;
  final stage = plan?.find(category, number);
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

/// Lembar langkah satu bagian.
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
                stage.title,
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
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
                      color: s.color,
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

/// Salin prompt AI untuk mengelompokkan kata yang belum punya kategori, lalu
/// arahkan ke halaman impor.
Future<void> askAiForCategories(
  BuildContext context,
  WidgetRef ref,
  int courseId,
) async {
  final words = await ref.read(courseWordsProvider(courseId).future);
  final groups = groupByCategory(words, (w) => w.category);
  await Clipboard.setData(
    ClipboardData(
      text: aiCategoryPrompt(
        [
          for (final w in words)
            if (categoryKey(w.category).isEmpty)
              (indonesian: w.indonesian, foreign: w.foreign),
        ],
        categories: [
          for (final g in groups)
            if (g.name.isNotEmpty) g.name,
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  final go = await showAlert(
    context,
    title: 'Prompt tersalin',
    message:
        '1. Tempel ke ChatGPT, Gemini, atau Claude. Daftar katamu sudah ikut '
        'di dalamnya.\n'
        '2. Unduh file CSV-nya.\n'
        '3. Unggah lewat Tambah dari file, lalu pilih Perbarui.\n\n'
        'Progres hafalan tidak berubah.',
    confirmLabel: 'Tambah dari file',
    cancelLabel: 'Nanti',
    align: TextAlign.start,
  );
  if (go == true && context.mounted) {
    context.go('/beranda/kursus/$courseId/impor');
  }
}

/// Daftar kategori. Semuanya boleh dipelajari dalam urutan apa pun.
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
      appBar: AppBar(title: const Text('Kategori')),
      body: AsyncView(
        value: plan,
        data: (p) {
          if (p.categories.isEmpty) {
            return const EmptyView(
              icon: Icons.post_add_outlined,
              title: 'Belum ada kata',
              message: 'Tambahkan kata dulu lewat Kelola Kata.',
            );
          }
          final current = p.current;
          final loose = p.categories
              .where((c) => c.key.isEmpty)
              .fold(0, (n, c) => n + c.total);
          Widget tile(Stage s) => _StageTile(
            title: p.categorized ? 'Bagian ${s.number}' : s.title,
            stage: s,
            state: p.stateOf(s),
            highlight: identical(s, current),
            onTap: () => showStageSheet(context, ref, courseId, p, s),
          );
          return ListView(
            padding: EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s2,
              Dimens.s5,
              MediaQuery.paddingOf(context).bottom + Dimens.s8,
            ),
            children: [
              Text(
                p.allDone
                    ? 'Semua kata sudah hafal. Kategori mana pun bisa diulang.'
                    : p.categorized
                    ? 'Pilih kategori mana saja, bebas urutannya.'
                    : 'Kelompokkan kata ke dalam kategori supaya belajarnya '
                          'per tema.',
                style: t.bodyMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              if (loose > 0) ...[
                const SizedBox(height: Dimens.s4),
                ListGroup(
                  children: [
                    ListGroupRow(
                      icon: Icons.auto_awesome_rounded,
                      color: HafalinColors.tilePurple,
                      title: '$loose kata belum punya kategori',
                      subtitle: 'Salin prompt AI untuk mengelompokkannya',
                      onTap: () => askAiForCategories(context, ref, courseId),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: Dimens.s4),
              for (final cat in p.categories)
                if (!p.categorized)
                  for (final s in cat.stages) ...[
                    tile(s),
                    const SizedBox(height: Dimens.s2),
                  ]
                else ...[
                  if (cat.stages.length == 1)
                    _StageTile(
                      title: cat.name,
                      stage: cat.stages.single,
                      state: p.stateOf(cat.stages.single),
                      highlight: identical(cat.stages.single, current),
                      onTap: () => showStageSheet(
                        context,
                        ref,
                        courseId,
                        p,
                        cat.stages.single,
                      ),
                    )
                  else
                    _CategoryBox(
                      key: ValueKey(cat.key),
                      category: cat,
                      open: current?.category == cat.key,
                      children: [for (final s in cat.stages) tile(s)],
                    ),
                  const SizedBox(height: Dimens.s2),
                ],
              const SizedBox(height: Dimens.s4),
              ListGroup(
                children: [
                  ListGroupRow(
                    icon: Icons.tune_rounded,
                    color: HafalinColors.tileGray,
                    title: 'Kata per bagian',
                    subtitle: 'Kategori yang lebih besar dibagi-bagi',
                    value: '$size',
                    onTap: () => showStageSizeSheet(context),
                  ),
                  ListGroupRow(
                    icon: Icons.school_rounded,
                    color: HafalinColors.tileIndigo,
                    title: 'Hafalin pilih sendiri',
                    subtitle: 'Tentukan sendiri jumlah dan urutan kata',
                    onTap: p.allDone
                        ? null
                        : () => context.push('/hafalin/$courseId'),
                  ),
                  ListGroupRow(
                    icon: Icons.replay_rounded,
                    title: 'Ulas Ulang',
                    subtitle: due > 0
                        ? '$due kata waktunya diulas'
                        : 'Ulang kata yang sudah hafal',
                    color: HafalinColors.tileOrange,
                    badge: due,
                    onTap: p.stages.any((s) => s.memorized > 0)
                        ? () => context.push('/ulas/$courseId')
                        : null,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kategori besar: ketuk untuk membuka atau menutup daftar bagiannya.
class _CategoryBox extends StatefulWidget {
  const _CategoryBox({
    super.key,
    required this.category,
    required this.open,
    required this.children,
  });
  final StageCategory category;
  final bool open;
  final List<Widget> children;

  @override
  State<_CategoryBox> createState() => _CategoryBoxState();
}

class _CategoryBoxState extends State<_CategoryBox> {
  late bool _open = widget.open;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final cat = widget.category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.all(Dimens.s3),
                child: Row(
                  children: [
                    _Badge(
                      color: cat.done
                          ? c.success
                          : c.primary.withValues(alpha: 0.12),
                      child: Icon(
                        cat.done ? Icons.check_rounded : Icons.folder_rounded,
                        color: cat.done ? c.surface : c.primary,
                      ),
                    ),
                    const SizedBox(width: Dimens.s3),
                    Expanded(
                      child: _Progress(
                        title: cat.name,
                        value: cat.progress,
                        done: cat.done,
                        line:
                            '${cat.memorized}/${cat.total} hafal · '
                            '${cat.stages.length} bagian',
                      ),
                    ),
                    const SizedBox(width: Dimens.s2),
                    Icon(
                      _open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: t.bodySmall?.color,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_open)
          for (final w in widget.children)
            Padding(
              padding: const EdgeInsets.only(left: Dimens.s5, top: Dimens.s2),
              child: w,
            ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: child,
  );
}

/// Nama, garis progres, dan keterangan singkat.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.title,
    required this.value,
    required this.done,
    required this.line,
  });
  final String title;
  final double value;
  final bool done;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            color: done ? c.success : c.primary,
            backgroundColor: c.border,
          ),
        ),
        const SizedBox(height: 4),
        Text(line, style: t.bodySmall),
      ],
    );
  }
}

/// Pilih jumlah kata per bagian. Sama dengan Pengaturan → Belajar.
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
              'Kata per bagian',
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: Dimens.s1),
            Text(
              'Kategori yang katanya lebih banyak dari ini dibagi menjadi '
              'beberapa bagian. Kata yang sudah hafal tetap hafal.',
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
    required this.title,
    required this.stage,
    required this.state,
    required this.highlight,
    required this.onTap,
  });
  final String title;
  final Stage stage;
  final StageState state;

  /// Bagian yang sedang dipelajari.
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = state == StageState.current;
    final locked = state == StageState.locked;
    final done = state == StageState.done;
    return Opacity(
      opacity: locked ? 0.55 : 1,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
          side: highlight
              ? BorderSide(color: c.primary, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s3),
            child: Row(
              children: [
                _Badge(
                  color: done
                      ? c.success
                      : locked
                      ? c.textSecondary.withValues(alpha: 0.15)
                      : c.primary.withValues(alpha: highlight ? 1 : 0.12),
                  child: done
                      ? Icon(Icons.check_rounded, color: c.surface)
                      : locked
                      ? Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: c.textSecondary,
                        )
                      : Icon(
                          Icons.folder_rounded,
                          color: highlight ? c.onPrimary : c.primary,
                        ),
                ),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: _Progress(
                    title: title,
                    value: stage.progress,
                    done: done,
                    line: '${stage.memorized}/${stage.total} hafal',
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
                      color: highlight
                          ? c.primary
                          : c.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      current
                          ? (stage.memorized == 0 ? 'Mulai' : 'Lanjut')
                          : 'Ulang',
                      style: TextStyle(
                        color: highlight ? c.onPrimary : c.primary,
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
