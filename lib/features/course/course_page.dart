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

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Dimens.s5,
        0,
        Dimens.s5,
        MediaQuery.paddingOf(context).bottom + Dimens.s6,
      ),
      children: [
        Text('${lang.name} · ${words.length} kata', style: t.bodySmall),
        const SizedBox(height: Dimens.s4),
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
            const SizedBox(width: Dimens.s3),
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
        const SizedBox(height: Dimens.s5),
        if (active != null) ...[
          _ResumeTile(session: active),
          const SizedBox(height: Dimens.s3),
        ],
        // Hafalin: satu-satunya tombol biru penuh.
        FilledButton.icon(
          onPressed: unlearned == 0
              ? null
              : () => context.push('/hafalin/${course.id}'),
          icon: const Icon(Icons.school_outlined),
          label: Text(
            unlearned == 0
                ? (words.isEmpty ? 'Hafalin (belum ada kata)' : 'Semua kata sudah hafal')
                : 'Hafalin',
          ),
        ),
        const SizedBox(height: Dimens.s3),
        _MenuTile(
          icon: Icons.replay_outlined,
          title: 'Ulas Ulang',
          subtitle: due > 0
              ? '$due kata waktunya diulas'
              : (memorized == 0
                    ? 'Belum ada kata hafal'
                    : 'Belum ada yang waktunya diulas'),
          enabled: memorized > 0,
          onTap: () => context.push('/ulas/${course.id}'),
        ),
        _MenuTile(
          icon: Icons.fitness_center_outlined,
          title: 'Latihan',
          subtitle: 'Kilat, der/die/das, Dengar dan Ketik, Kata Bandel, Bebas',
          enabled: words.isNotEmpty,
          onTap: () => context.go('/beranda/kursus/${course.id}/latihan'),
        ),
        _MenuTile(
          icon: Icons.edit_note_outlined,
          title: 'Kelola Kata',
          subtitle: 'Cari, tambah, ubah, hapus',
          onTap: () => context.go('/beranda/kursus/${course.id}/kata'),
        ),
      ],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: t.headlineMedium?.copyWith(color: valueColor),
          ),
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

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: Dimens.s1),
    enabled: enabled,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
