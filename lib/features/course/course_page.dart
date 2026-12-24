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
import '../stages/stage_page.dart';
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
    final id = course.id;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Dimens.s5,
        Dimens.s2,
        Dimens.s5,
        MediaQuery.paddingOf(context).bottom + Dimens.s8,
      ),
      children: [
        // Judul dan progres.
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.name,
                    style: t.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: Dimens.s1),
                  Text(
                    '${lang.name} · ${words.length} kata',
                    style: t.bodyMedium?.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Dimens.s4),
            _ProgressRing(value: progress),
          ],
        ),
        const SizedBox(height: Dimens.s3),
        Wrap(
          spacing: Dimens.s2,
          runSpacing: Dimens.s2,
          children: [
            _StatPill(
              label: '$unlearned belum hafal',
              onTap: () => context.go('/beranda/kursus/$id/daftar'),
            ),
            _StatPill(
              label: '$memorized sudah hafal',
              color: c.success,
              onTap: () => context.go('/beranda/kursus/$id/daftar?tab=hafal'),
            ),
          ],
        ),
        if (active != null) ...[
          const SizedBox(height: Dimens.s5),
          _ResumeTile(session: active),
        ],
        if (words.isEmpty) ...[
          const SizedBox(height: Dimens.s6),
          EmptyView(
            icon: Icons.post_add_outlined,
            title: 'Belum ada kata',
            message: 'Tambahkan kata lewat Kelola Kata atau dari file.',
          ),
        ] else ...[
          const SizedBox(height: Dimens.s5),
          _StageRow(courseId: id),
          const SizedBox(height: Dimens.s6),
          const _GroupTitle('Latihan'),
          _PracticeFold(courseId: id),
          const SizedBox(height: Dimens.s6),
          const _GroupTitle(
            'Uji Hafalan',
            note:
                'Penentu hafal: kata naik ke Sudah Hafal kalau diketik '
                'benar di sini.',
          ),
          _HafalinCard(
            unlearned: unlearned,
            onStart: unlearned == 0 ? null : () => context.push('/hafalin/$id'),
          ),
          const SizedBox(height: Dimens.s2),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.replay_outlined,
                title: 'Ulas Ulang',
                subtitle: memorized == 0
                    ? 'Belum ada kata hafal'
                    : due > 0
                    ? '$due kata waktunya diulas'
                    : 'Belum ada yang waktunya diulas',
                action: 'Ulas',
                highlight: due > 0,
                onTap: memorized == 0 ? null : () => context.push('/ulas/$id'),
              ),
            ],
          ),
        ],
        const SizedBox(height: Dimens.s6),
        ListGroup(
          children: [
            ListGroupRow(
              icon: Icons.edit_note_outlined,
              title: 'Kelola Kata',
              subtitle: 'Cari, tambah, ubah, hapus',
              action: 'Buka',
              onTap: () => context.go('/beranda/kursus/$id/kata'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tahap belajar: tombol rutin harian, dibuat biru supaya mudah ditemukan.
class _StageRow extends ConsumerWidget {
  const _StageRow({required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(stagePlanProvider(courseId)).value;
    final cur = plan?.current;
    final done = plan?.allDone ?? false;
    final t = Theme.of(context).textTheme;
    const fg = HafalinColors.onBrand;
    final title = done
        ? 'Semua tahap selesai'
        : cur == null
        ? 'Tahap Belajar'
        : 'Tahap ${cur.number} dari ${plan!.stages.length}';
    final subtitle = done
        ? 'Ulangi tahap mana pun kapan saja'
        : cur == null
        ? 'Menghitung...'
        : '${cur.memorized}/${cur.total} kata hafal di tahap ini';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: HafalinColors.brandGradient,
        borderRadius: BorderRadius.circular(Dimens.cardRadius),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(Dimens.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/tahap/$courseId'),
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fg.withValues(alpha: 0.18),
                      ),
                      child: Icon(
                        done ? Icons.emoji_events_outlined : Icons.flag_rounded,
                        color: fg,
                      ),
                    ),
                    const SizedBox(width: Dimens.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                              color: fg.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Dimens.s2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s4,
                        vertical: Dimens.s2,
                      ),
                      decoration: BoxDecoration(
                        color: fg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        done ? 'Lihat' : 'Lanjut',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          color: HafalinColors.brandBottom,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cur != null && !done) ...[
                  const SizedBox(height: Dimens.s3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: cur.progress,
                      minHeight: 6,
                      color: fg,
                      backgroundColor: fg.withValues(alpha: 0.22),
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

/// Uji Hafalan utama. Dibuat beda karena inilah yang menentukan hafal.
class _HafalinCard extends StatelessWidget {
  const _HafalinCard({required this.unlearned, required this.onStart});
  final int unlearned;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final accent = c.success;
    return Container(
      padding: const EdgeInsets.all(Dimens.s4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(accent.withValues(alpha: 0.08), c.surface),
        borderRadius: BorderRadius.circular(Dimens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.18),
                ),
                child: Icon(Icons.school_rounded, color: accent),
              ),
              const SizedBox(width: Dimens.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hafalin',
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      unlearned == 0
                          ? 'Semua kata sudah hafal'
                          : 'Pelajari kata baru, lalu ketik jawabannya. '
                                '$unlearned kata belum hafal.',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimens.s3),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: c.surface,
              ),
              onPressed: onStart,
              icon: const Icon(Icons.edit_rounded, size: 20),
              label: const Text('Mulai Uji Hafalin'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar latihan yang bisa dibuka dan ditutup. Tertutup sejak awal.
class _PracticeFold extends StatefulWidget {
  const _PracticeFold({required this.courseId});
  final int courseId;

  @override
  State<_PracticeFold> createState() => _PracticeFoldState();
}

class _PracticeFoldState extends State<_PracticeFold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final d = Motion.of(context, Motion.page);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Dimens.cardRadius),
            side: BorderSide(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s3 + 2),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.primary.withValues(alpha: 0.14),
                    ),
                    child: Icon(
                      Icons.fitness_center_rounded,
                      color: c.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: Dimens.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih latihan',
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Pemanasan sebelum uji. Boleh diulang sesering '
                          'mungkin.',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Dimens.s2),
                  AnimatedContainer(
                    duration: d,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimens.s3,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: _open ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _open ? 'Tutup' : 'Buka',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: c.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 2),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: d,
                          child: Icon(
                            Icons.expand_more_rounded,
                            size: 18,
                            color: c.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: d,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: Dimens.s2),
                  child: Appear(
                    child: PracticeGroup(courseId: widget.courseId),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, {this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(left: Dimens.s1, bottom: Dimens.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (note != null) Text(note!, style: t.bodySmall),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        fit: StackFit.expand,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: Motion.of(context, const Duration(milliseconds: 500)),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CircularProgressIndicator(
              value: v,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: c.success,
              backgroundColor: c.border,
            ),
          ),
          Center(
            child: Text(
              '${(value * 100).round()}%',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.onTap, this.color});
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = color ?? c.textSecondary;
    return Material(
      color: fg.withValues(alpha: 0.10),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s3 + 2,
            vertical: Dimens.s2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color ?? c.text,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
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
