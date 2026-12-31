import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/confusion.dart';
import '../../domain/language.dart';
import '../../domain/session_engine.dart';
import '../../domain/models.dart';
import '../confusion/confusion_page.dart';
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
    // Urutan pembelajaran di Beranda: yang terakhir dibuka paling atas.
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
            IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () async {
                final gone = await showCourseMenu(
                  context,
                  ref,
                  course.value!,
                  words.value?.length ?? 0,
                  onImport: () =>
                      context.go('/beranda/kursus/${widget.courseId}/impor'),
                );
                if (gone && context.mounted) context.go('/beranda');
              },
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
    final topics = ref.watch(courseGrammarProvider(id)).value?.length ?? 0;
    final talks = ref.watch(courseConversationsProvider(id)).value?.length ?? 0;
    final reading = [
      ListGroupRow(
        icon: Icons.auto_stories_rounded,
        title: 'Grammar',
        subtitle: topics == 0
            ? 'Aturan bahasa dan latihannya'
            : '$topics materi dan latihannya',
        color: HafalinColors.tileIndigo,
        onTap: () => context.push('/grammar/$id'),
      ),
      ListGroupRow(
        icon: Icons.forum_rounded,
        title: 'Percakapan',
        subtitle: talks == 0
            ? 'Contoh obrolan yang bisa jadi soal'
            : '$talks contoh obrolan dan latihannya',
        color: HafalinColors.tilePink,
        onTap: () => context.push('/percakapan/$id'),
      ),
    ];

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
                  Text(course.name, style: t.headlineMedium),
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
                icon: Icons.edit_note_rounded,
                title: 'Kelola Kata',
                subtitle: 'Cari, tambah, ubah, hapus',
                onTap: () => context.go('/beranda/kursus/$id/kata'),
              ),
              ...reading,
            ],
          ),
        ] else ...[
          const SizedBox(height: Dimens.s5),
          _StageCard(courseId: id),
          const SizedBox(height: Dimens.s3),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.menu_book_rounded,
                title: 'Buku Kata',
                subtitle: 'Baca semua kata dan kalimat, tanpa latihan',
                color: HafalinColors.tileTeal,
                onTap: () => context.push('/buku/$id'),
              ),
              ...reading,
              if (memorized > 0)
                ListGroupRow(
                  icon: Icons.replay_rounded,
                  title: 'Ulas Ulang',
                  subtitle: due > 0
                      ? '$due kata waktunya diulas'
                      : 'Boleh diulas kapan saja',
                  color: HafalinColors.tileOrange,
                  badge: due,
                  onTap: () => context.push('/ulas/$id'),
                ),
            ],
          ),
          const SizedBox(height: Dimens.s6),
          _PracticeList(courseId: id),
        ],
      ],
    );
  }
}

/// Kartu utama: kategori yang sedang dipelajari. Satu tombol besar membuka
/// langkah Kenali, Latih, dan Uji untuk bagian itu.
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
    final cat = cur == null ? null : plan.categoryOf(cur);
    final parts = cat?.stages.length ?? 1;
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
            children: [
              Expanded(
                child: Text(
                  done ? 'Semua kategori selesai' : cat!.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: Dimens.s2),
              _GlassPill(
                label: plan.categorized ? 'Semua kategori' : 'Lihat semua',
                onTap: () => context.push('/kategori/$courseId'),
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
                : '${parts > 1 ? 'Bagian ${cur.number} dari $parts · ' : ''}'
                      '${cur.memorized}/${cur.total} kata hafal',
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
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              onPressed: done
                  ? () => context.push('/kategori/$courseId')
                  : () => showStageSheet(context, ref, courseId, plan, cur),
              child: Text(
                done
                    ? 'Lihat semua kategori'
                    : cur.memorized == 0
                    ? 'Mulai belajar'
                    : 'Lanjut belajar',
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

/// Latihan dalam kisi berwarna. Secara bawaan soalnya dari kategori yang
/// sedang dipelajari supaya katanya makin familiar.
class _PracticeList extends ConsumerStatefulWidget {
  const _PracticeList({required this.courseId});
  final int courseId;

  @override
  ConsumerState<_PracticeList> createState() => _PracticeListState();
}

class _PracticeListState extends ConsumerState<_PracticeList> {
  bool _stageOnly = true;

  @override
  Widget build(BuildContext context) {
    final id = widget.courseId;
    final t = Theme.of(context).textTheme;
    final plan = ref.watch(stagePlanProvider(id)).value;
    final a = ref.watch(practiceAvailabilityProvider(id)).value;
    // Kalau bagian itu sudah mencakup semua kata, tidak ada yang dipilih.
    final cur = plan == null || plan.stages.length < 2 ? null : plan.current;
    final scoped = _stageOnly && cur != null;
    final ids = scoped ? cur.wordIds : null;
    final starred = [
      for (final w
          in ref.watch(courseWordsProvider(id)).value ?? const <Word>[])
        if (w.starred) w.id,
    ];
    final pairs =
        ref.watch(confusedPairsProvider(id)).value ?? const <ConfusedPair>[];

    _Tile practice(
      PracticeType type,
      IconData icon,
      Color color,
      String title,
      String line,
    ) => _Tile(
      icon: icon,
      color: color,
      title: title,
      line: a!.reasons[type] ?? line,
      onTap: a.reasons[type] != null
          ? null
          : () => context.push('/latihan/$id/${type.id}', extra: ids),
    );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s1,
        Dimens.s5,
        Dimens.s1,
        Dimens.s3,
      ),
      child: Text(text, style: t.titleMedium),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimens.s1),
          child: Text('Latihan', style: t.titleLarge),
        ),
        if (cur != null) ...[
          const SizedBox(height: Dimens.s3),
          Segments<bool>(
            values: const [true, false],
            selected: _stageOnly,
            label: (v) => !v
                ? 'Semua kata'
                : plan!.categoryOf(cur).stages.length > 1
                ? 'Bagian ini (${cur.total} kata)'
                : 'Kategori ini (${cur.total} kata)',
            onSelected: (v) => setState(() => _stageOnly = v),
          ),
        ],
        if (a == null)
          const SizedBox(height: 160, child: LoadingView())
        else ...[
          const SizedBox(height: Dimens.s4),
          _TileGrid([
            practice(
              PracticeType.bebas,
              Icons.tune_rounded,
              HafalinColors.tileBlue,
              'Latihan Bebas',
              '4 Pilihan, Bolak-Balik, atau Ketik',
            ),
            _Tile(
              icon: Icons.join_inner_rounded,
              color: HafalinColors.tileTeal,
              title: 'Cocokkan',
              line: a.matchReason ?? 'Pasangkan kata dengan artinya',
              onTap: a.matchReason != null
                  ? null
                  : () => context.push('/cocokkan/$id', extra: ids),
            ),
            _Tile(
              icon: Icons.bolt_rounded,
              color: HafalinColors.tileYellow,
              title: 'Kilat',
              line: a.reasons[PracticeType.kilat] ?? 'Santai atau 60 detik',
              onTap: a.reasons[PracticeType.kilat] != null
                  ? null
                  : () => context.push('/kilat/$id', extra: ids),
            ),
            if (a.language.isGerman)
              practice(
                PracticeType.artikel,
                Icons.text_fields_rounded,
                HafalinColors.tileOrange,
                'der / die / das',
                'Tebak artikelnya',
              ),
          ]),
          heading('Kalimat'),
          _TileGrid([
            practice(
              PracticeType.kalimat,
              Icons.short_text_rounded,
              HafalinColors.tilePurple,
              'Lengkapi Kalimat',
              'Isi kata yang kosong',
            ),
            _Tile(
              icon: Icons.swap_horiz_rounded,
              color: HafalinColors.tileIndigo,
              title: 'Susun Kalimat',
              line: a.orderReason ?? 'Urutkan kata yang teracak',
              onTap: a.orderReason != null
                  ? null
                  : () => context.push('/susun/$id', extra: ids),
            ),
          ]),
          heading('Dengar dan bicara'),
          _TileGrid([
            _Tile(
              icon: Icons.headphones_rounded,
              color: HafalinColors.tilePink,
              title: 'Dengarkan Otomatis',
              // Butuh suara yang sama dengan Dengar dan Ketik.
              line: a.reasons[PracticeType.dengar] ?? 'Dibacakan berurutan',
              onTap: a.reasons[PracticeType.dengar] != null
                  ? null
                  : () => context.push('/dengarkan/$id', extra: ids),
            ),
            practice(
              PracticeType.dengar,
              Icons.hearing_rounded,
              HafalinColors.tileGreen,
              'Dengar dan Ketik',
              'Ketik kata yang terdengar',
            ),
            _Tile(
              icon: Icons.mic_rounded,
              color: HafalinColors.tilePurple,
              title: 'Ucapkan',
              line: a.speakReason ?? 'Nilai kejelasan ucapanmu',
              onTap: a.speakReason != null
                  ? null
                  : () => context.push('/ucapkan/$id', extra: ids),
            ),
          ]),
        ],
        heading('Kata pilihan'),
        ListGroup(
          children: [
            ListGroupRow(
              icon: Icons.star_rounded,
              color: HafalinColors.tileYellow,
              title: 'Kata Berbintang',
              subtitle: starred.isEmpty
                  ? 'Ketuk bintang di kartu untuk menandai kata'
                  : '',
              value: starred.isEmpty ? null : '${starred.length}',
              onTap: starred.isEmpty
                  ? null
                  : () => context.push('/latihan/$id/bebas', extra: starred),
            ),
            ListGroupRow(
              icon: Icons.replay_circle_filled_rounded,
              color: HafalinColors.tilePink,
              title: 'Kata Bandel',
              subtitle:
                  a?.reasons[PracticeType.bandel] ?? 'Kata yang sering salah',
              value: a == null || a.stubborn.isEmpty
                  ? null
                  : '${a.stubborn.length}',
              onTap: a == null || a.reasons[PracticeType.bandel] != null
                  ? null
                  : () => context.push(
                      '/latihan/$id/${PracticeType.bandel.id}',
                      extra: ids,
                    ),
            ),
            ListGroupRow(
              icon: Icons.compare_rounded,
              color: HafalinColors.tileIndigo,
              title: 'Mirip tapi Beda',
              subtitle: 'Bandingkan kata yang mudah tertukar',
              onTap: () => context.push('/mirip/$id'),
            ),
            ListGroupRow(
              icon: Icons.compare_arrows_rounded,
              color: HafalinColors.tileTeal,
              title: 'Sering Tertukar',
              subtitle: pairs.isEmpty ? 'Belum ada kata yang tertukar' : '',
              value: pairs.isEmpty ? null : '${pairs.length}',
              onTap: pairs.isEmpty ? null : () => context.push('/tertukar/$id'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Kisi dua kolom. Satu kolom kalau tulisannya besar atau layarnya sempit.
class _TileGrid extends StatelessWidget {
  const _TileGrid(this.tiles);
  final List<_Tile> tiles;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(16) > 20;
    if (big || MediaQuery.sizeOf(context).width < 330) {
      return ListGroup(
        children: [
          for (final e in tiles)
            ListGroupRow(
              icon: e.icon,
              color: e.color,
              title: e.title,
              subtitle: e.line,
              onTap: e.onTap,
            ),
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Dimens.s3),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[i]),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.line,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final on = onTap != null;
    return Pressable(
      enabled: on,
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Dimens.groupRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Opacity(
            opacity: on ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(icon, on ? color : HafalinColors.tileGray, size: 36),
                  const SizedBox(height: Dimens.s3),
                  Text(title, style: t.titleSmall),
                  const SizedBox(height: 2),
                  Text(line, style: t.bodySmall),
                ],
              ),
            ),
          ),
        ),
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
            duration: Motion.of(context, Motion.page),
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
                fontWeight: FontWeight.w700,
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
