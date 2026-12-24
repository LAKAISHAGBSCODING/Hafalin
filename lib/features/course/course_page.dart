import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/language.dart';
import '../../domain/session_engine.dart';
import '../practice/practice_list_page.dart';
import 'course_actions.dart';
import 'course_providers.dart';

/// Menu Pembelajaran.
class CoursePage extends ConsumerStatefulWidget {
  const CoursePage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends ConsumerState<CoursePage> {
  @override
  void initState() {
    super.initState();
    // Dipakai Belajar Hari Ini untuk memilih sumber kata baru.
    Future.microtask(() async {
      await ref
          .read(courseRepoProvider)
          .markOpened(widget.courseId, ref.read(clockProvider)());
      ref.read(refreshTickProvider.notifier).bump();
    });
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId));
    final words = ref.watch(courseWordsProvider(widget.courseId));
    return Scaffold(
      appBar: AppBar(
        title: Text(course.value?.name ?? ''),
        actions: [
          if (course.value != null)
            PopupMenuButton<String>(
              tooltip: 'Menu',
              icon: const Icon(Icons.more_vert),
              onSelected: (v) async {
                final c = course.value!;
                switch (v) {
                  case 'impor':
                    context.go('/beranda/kursus/${c.id}/impor');
                  case 'ubah':
                    await renameCourse(context, ref, c);
                  case 'bagikan':
                    await shareCourse(context, ref, c);
                  case 'hapus':
                    final ok = await deleteCourse(
                      context,
                      ref,
                      c,
                      words.value?.length ?? 0,
                    );
                    if (ok && context.mounted) context.go('/beranda');
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'impor', child: Text('Tambah dari file')),
                PopupMenuItem(value: 'ubah', child: Text('Ubah nama')),
                PopupMenuItem(value: 'bagikan', child: Text('Bagikan')),
                PopupMenuItem(value: 'hapus', child: Text('Hapus')),
              ],
            ),
        ],
      ),
      body: AsyncView(
        value: course,
        onRetry: () => ref.invalidate(courseProvider(widget.courseId)),
        data: (c) => c == null
            ? const EmptyView(
                icon: Icons.search_off,
                title: 'Pembelajaran tidak ditemukan',
              )
            : AsyncView(
                value: words,
                data: (list) => _Body(course: c, words: list),
              ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.course, required this.words});
  final Course course;
  final List<Word> words;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final memorized = words.where((w) => w.memorized).length;
    final unlearned = words.length - memorized;
    final due = ref.watch(courseDueProvider(course.id));
    final active = ref.watch(activeSessionProvider(course.id)).value;
    final lang = Language.of(course.language);

    final progress = words.isEmpty ? 0.0 : memorized / words.length;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Dimens.s5,
        0,
        Dimens.s5,
        MediaQuery.paddingOf(context).bottom + Dimens.s6,
      ),
      children: [
        // Ringkasan progres: angka bisa diketuk untuk membuka daftar kata.
        SurfaceBox(
          radius: Dimens.cardRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${lang.name} · ${words.length} kata',
                      style: t.bodySmall,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}% hafal',
                    style: t.labelMedium?.copyWith(color: c.primary),
                  ),
                ],
              ),
              const SizedBox(height: Dimens.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: c.success,
                  backgroundColor: c.border,
                ),
              ),
              const SizedBox(height: Dimens.s3),
              Row(
                children: [
                  Expanded(
                    child: _CountBox(
                      label: 'Belum Hafal',
                      value: unlearned,
                      onTap: () =>
                          context.go('/beranda/kursus/${course.id}/daftar'),
                    ),
                  ),
                  const SizedBox(width: Dimens.s2),
                  Expanded(
                    child: _CountBox(
                      label: 'Sudah Hafal',
                      value: memorized,
                      valueColor: c.success,
                      onTap: () => context.go(
                        '/beranda/kursus/${course.id}/daftar?tab=hafal',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Dimens.s4),
        if (active != null) ...[
          _ResumeTile(session: active),
          const SizedBox(height: Dimens.s3),
        ],
        // Dua aksi utama berdampingan. Hafalin satu-satunya yang biru penuh.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.school_outlined,
                  title: 'Hafalin',
                  subtitle: words.isEmpty
                      ? 'Belum ada kata'
                      : unlearned == 0
                      ? 'Semua sudah hafal'
                      : '$unlearned kata baru',
                  primary: true,
                  onTap: unlearned == 0
                      ? null
                      : () => context.push('/hafalin/${course.id}'),
                ),
              ),
              const SizedBox(width: Dimens.s2),
              Expanded(
                child: _ActionCard(
                  icon: Icons.replay_outlined,
                  title: 'Ulas Ulang',
                  subtitle: due > 0
                      ? '$due waktunya diulas'
                      : (memorized == 0
                            ? 'Belum ada hafalan'
                            : 'Belum waktunya'),
                  badge: due > 0 ? '$due' : null,
                  onTap: memorized == 0
                      ? null
                      : () => context.push('/ulas/${course.id}'),
                ),
              ),
            ],
          ),
        ),
        if (words.isNotEmpty) ...[
          const SizedBox(height: Dimens.s5),
          const SectionLabel('Latihan'),
          const SizedBox(height: Dimens.s2),
          PracticeGrid(courseId: course.id),
        ],
        const SizedBox(height: Dimens.s5),
        OutlinedButton.icon(
          onPressed: () => context.go('/beranda/kursus/${course.id}/kata'),
          icon: const Icon(Icons.edit_note_outlined),
          label: const Text('Kelola Kata'),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool primary;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final enabled = onTap != null;
    final brand = primary && enabled;
    final fg = brand ? HafalinColors.onBrand : c.text;
    final radius = BorderRadius.circular(Dimens.cardRadius);
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: brand ? HafalinColors.brandGradient : null,
          color: brand ? null : c.surface,
          borderRadius: radius,
          border: brand ? null : Border.all(color: c.border),
          boxShadow: brand
              ? [
                  BoxShadow(
                    color: HafalinColors.brandBottom.withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: brand
                              ? Colors.white.withValues(alpha: 0.18)
                              : c.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: brand ? fg : c.primary),
                      ),
                      const Spacer(),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimens.s2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.primary,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            badge!,
                            style: t.labelSmall?.copyWith(color: c.onPrimary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Dimens.s4),
                  Text(
                    title,
                    style: t.titleMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: t.bodySmall?.copyWith(
                      color: brand
                          ? fg.withValues(alpha: 0.85)
                          : c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox({
    required this.label,
    required this.value,
    required this.onTap,
    this.valueColor,
  });

  final String label;
  final int value;
  final VoidCallback onTap;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SurfaceBox(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.s3,
        vertical: Dimens.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: t.headlineMedium?.copyWith(color: valueColor)),
          Row(
            children: [
              Expanded(child: Text(label, style: t.bodySmall)),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: context.colors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResumeTile extends StatelessWidget {
  const _ResumeTile({required this.session});
  final StudySession session;

  @override
  Widget build(BuildContext context) {
    SessionState state;
    try {
      state = SessionState.fromJson(
        (jsonDecode(session.state) as Map).cast<String, Object?>(),
      );
    } catch (_) {
      state = SessionState(phase: SessionPhase.cards, queue: []);
    }
    final done = state.answeredFirst;
    final total = state.firstCount;
    return OutlinedButton.icon(
      onPressed: () => context.push('/sesi/${session.id}'),
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text('Lanjutkan Sesi ($done/$total)'),
    );
  }
}
