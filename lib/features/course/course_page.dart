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
import '../../domain/models.dart';
import '../practice/practice_providers.dart';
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
            IconButton(
              tooltip: 'Kelola Kata',
              icon: const Icon(Icons.edit_note_rounded),
              onPressed: () =>
                  context.go('/beranda/kursus/${widget.courseId}/kata'),
            ),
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
    final active =
        ref.watch(activeSessionProvider(course.id)).value ??
        const <StudySession>[];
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
        if (active.isNotEmpty) const SizedBox(height: Dimens.s3),
        for (final s in active) ...[
          const SizedBox(height: Dimens.s2),
          _ResumeTile(session: s),
        ],
        if (words.isEmpty) ...[
          const SizedBox(height: Dimens.s6),
          const EmptyView(
            icon: Icons.post_add_outlined,
            title: 'Belum ada kata',
            message: 'Tambahkan kata lewat Kelola Kata atau dari file.',
          ),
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
        ] else ...[
          const SizedBox(height: Dimens.s5),
          _StageCard(courseId: id),
          if (memorized > 0) ...[
            const SizedBox(height: Dimens.s3),
            ListGroup(
              children: [
                ListGroupRow(
                  icon: Icons.replay_rounded,
                  title: 'Ulas Ulang',
                  subtitle: due > 0
                      ? '$due kata waktunya diulas'
                      : 'Belum ada yang waktunya diulas',
                  action: 'Ulas',
                  highlight: due > 0,
                  onTap: () => context.push('/ulas/$id'),
                ),
              ],
            ),
          ],
          const SizedBox(height: Dimens.s6),
          _PracticeList(courseId: id),
        ],
      ],
    );
  }
}

/// Kartu utama: tahap yang sedang berjalan. Satu tombol besar membuka
/// langkah Kenali, Latih, dan Uji untuk tahap itu.
class _StageCard extends ConsumerWidget {
  const _StageCard({required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(stagePlanProvider(courseId)).value;
    final t = Theme.of(context).textTheme;
    const fg = HafalinColors.onBrand;
    if (plan == null) return const SizedBox(height: 170);
    final cur = plan.current;
    final done = plan.allDone || cur == null;
    return Container(
      decoration: BoxDecoration(
        gradient: HafalinColors.brandGradient,
        borderRadius: BorderRadius.circular(Dimens.cardRadius),
      ),
      padding: const EdgeInsets.all(Dimens.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  done
                      ? 'Semua tahap selesai'
                      : 'Tahap ${cur.number} dari ${plan.stages.length}',
                  style: t.titleLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: Dimens.s2),
              _GlassPill(
                label: 'Semua tahap',
                onTap: () => context.push('/tahap/$courseId'),
              ),
            ],
          ),
          const SizedBox(height: Dimens.s3),
          if (!done) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: cur.progress,
                minHeight: 8,
                color: fg,
                backgroundColor: fg.withValues(alpha: 0.22),
              ),
            ),
            const SizedBox(height: Dimens.s2),
          ],
          Text(
            done
                ? 'Semua kata sudah hafal. Jaga dengan Ulas Ulang.'
                : '${cur.memorized}/${cur.total} kata hafal di tahap ini',
            style: t.bodyMedium?.copyWith(color: fg.withValues(alpha: 0.88)),
          ),
          const SizedBox(height: Dimens.s5),
          SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: fg,
                foregroundColor: HafalinColors.brandBottom,
                textStyle: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              onPressed: done
                  ? () => context.push('/tahap/$courseId')
                  : () => showStageSheet(context, ref, courseId, plan, cur),
              child: Text(
                done ? 'Lihat semua tahap' : 'Lanjut Tahap ${cur.number}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const fg = HafalinColors.onBrand;
    return Material(
      color: fg.withValues(alpha: 0.18),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s3 + 2,
            vertical: 12,
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

/// Latihan sebagai daftar ke bawah. Secara bawaan soalnya dari tahap yang
/// sedang berjalan supaya kata tahap itu makin familiar.
class _PracticeList extends ConsumerStatefulWidget {
  const _PracticeList({required this.courseId});
  final int courseId;

  @override
  ConsumerState<_PracticeList> createState() => _PracticeListState();
}

class _PracticeListState extends ConsumerState<_PracticeList> {
  bool _stageOnly = true;

  static const _order = [
    PracticeType.bebas,
    PracticeType.kilat,
    PracticeType.artikel,
    PracticeType.dengar,
    PracticeType.bandel,
  ];

  static const _icons = {
    PracticeType.bebas: Icons.tune_rounded,
    PracticeType.kilat: Icons.bolt_rounded,
    PracticeType.artikel: Icons.text_fields_rounded,
    PracticeType.dengar: Icons.hearing_rounded,
    PracticeType.bandel: Icons.report_gmailerrorred_rounded,
  };

  static const _lines = {
    PracticeType.bebas: '4 Pilihan, Bolak-Balik, atau Ketik',
    PracticeType.kilat: 'Jawab secepatnya dalam 60 detik',
    PracticeType.artikel: 'Tebak der, die, atau das',
    PracticeType.dengar: 'Dengarkan, lalu ketik katanya',
    PracticeType.bandel: 'Ulang kata yang sering salah',
  };

  @override
  Widget build(BuildContext context) {
    final id = widget.courseId;
    final t = Theme.of(context).textTheme;
    final plan = ref.watch(stagePlanProvider(id)).value;
    final avail = ref.watch(practiceAvailabilityProvider(id));
    final a = avail.value;
    final cur = plan == null || plan.allDone ? null : plan.current;
    final scoped = _stageOnly && cur != null;
    final ids = scoped ? cur.wordIds : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: Dimens.s1),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Latihan',
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (cur != null)
                _ScopeToggle(
                  stageLabel: 'Tahap ${cur.number}',
                  stageOnly: _stageOnly,
                  onChanged: (v) => setState(() => _stageOnly = v),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s1,
            Dimens.s1,
            Dimens.s1,
            Dimens.s3,
          ),
          child: Text(
            scoped
                ? 'Soal dari ${cur.total} kata Tahap ${cur.number}.'
                : 'Soal dari semua kata.',
            style: t.bodySmall,
          ),
        ),
        if (a == null)
          const SizedBox(height: 120, child: LoadingView())
        else
          ListGroup(
            children: [
              for (final type in _order)
                ListGroupRow(
                  icon: _icons[type]!,
                  title: type.label,
                  subtitle:
                      a.reasons[type] ??
                      (type == PracticeType.bandel && a.stubborn.isNotEmpty
                          ? '${a.stubborn.length} kata sering salah'
                          : _lines[type]!),
                  onTap: a.reasons[type] != null
                      ? null
                      : () => type == PracticeType.kilat
                            ? context.push('/kilat/$id', extra: ids)
                            : context.push(
                                '/latihan/$id/${type.id}',
                                extra: ids,
                              ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ScopeToggle extends StatelessWidget {
  const _ScopeToggle({
    required this.stageLabel,
    required this.stageOnly,
    required this.onChanged,
  });
  final String stageLabel;
  final bool stageOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget seg(String label, bool value) {
      final on = stageOnly == value;
      return GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.appear),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s3,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: on ? c.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: on ? c.onPrimary : c.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [seg(stageLabel, true), seg('Semua', false)],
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
            vertical: 14,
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
    String name;
    try {
      name =
          SessionOptions.fromJson(
            (jsonDecode(session.options) as Map).cast<String, Object?>(),
          ).practice?.label ??
          (session.kind == SessionKind.ulas.id ? 'Ulas Ulang' : 'Hafalin');
    } catch (_) {
      name = 'Sesi';
    }
    final done = state.answeredFirst;
    final total = state.firstCount;
    return OutlinedButton.icon(
      onPressed: () => context.push('/sesi/${session.id}'),
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text('Lanjutkan $name ($done/$total)'),
    );
  }
}
