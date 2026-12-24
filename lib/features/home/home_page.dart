import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';
import '../../domain/language.dart';
import '../course/course_actions.dart';
import 'home_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(courseSummariesProvider);
    final t = Theme.of(context).textTheme;
    final bottom = MediaQuery.paddingOf(context).bottom + Dimens.s4;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                Dimens.s5,
                Dimens.s5,
                Dimens.s4,
              ),
              sliver: const SliverToBoxAdapter(child: _Brand()),
            ),
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: Dimens.s5),
              sliver: SliverToBoxAdapter(child: _TodayButton()),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                Dimens.s6,
                Dimens.s4,
                Dimens.s2,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(child: Text('Pembelajaran', style: t.titleMedium)),
                    TextButton.icon(
                      onPressed: () => context.go('/beranda/tambah'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimens.s3,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Tambah'),
                    ),
                  ],
                ),
              ),
            ),
            ...courses.when(
              loading: () => [
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingView(),
                ),
              ],
              error: (e, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(courseSummariesProvider),
                  ),
                ),
              ],
              data: (list) => list.isEmpty
                  ? [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyView(
                          icon: Icons.menu_book_outlined,
                          title: 'Belum ada pembelajaran',
                          message:
                              'Buat pembelajaran baru, lalu unggah file '
                              'kosakata atau isi kata satu per satu.',
                          action: OutlinedButton.icon(
                            onPressed: () => context.go('/beranda/tambah'),
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Pembelajaran'),
                          ),
                        ),
                      ),
                    ]
                  : [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          Dimens.s5,
                          0,
                          Dimens.s5,
                          bottom,
                        ),
                        sliver: SliverList.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: Dimens.s3),
                          itemBuilder: (_, i) => _CourseTile(list[i]),
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu-satunya tombol biru penuh di Beranda.
class _TodayButton extends ConsumerWidget {
  const _TodayButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(todayPlanProvider);
    final subtitle = plan.when(
      data: todaySummary,
      loading: () => 'Menghitung...',
      error: (_, _) => 'Tidak bisa menghitung jadwal',
    );
    final plannedNothing = plan.value?.isDone ?? false;
    return Semantics(
      button: true,
      label: 'Belajar Hari Ini, $subtitle',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: HafalinColors.brandGradient,
          borderRadius: BorderRadius.circular(Dimens.cardRadius),
          boxShadow: [
            BoxShadow(
              color: HafalinColors.brandBottom.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Dimens.cardRadius),
            onTap: () => context.push('/hari-ini'),
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s5),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      plannedNothing
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      color: HafalinColors.onBrand,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: Dimens.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Belajar Hari Ini',
                          style: TextStyle(
                            color: HafalinColors.onBrand,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: HafalinColors.onBrand.withValues(
                              alpha: 0.85,
                            ),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: HafalinColors.onBrand,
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

/// Logo kecil dan nama aplikasi di kiri atas Beranda.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: HafalinColors.brandGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'H',
            style: TextStyle(
              color: HafalinColors.onBrand,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: Dimens.s3),
        Text(
          'Hafalin',
          style: TextStyle(
            color: c.text,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _CourseTile extends ConsumerWidget {
  const _CourseTile(this.s);
  final CourseSummary s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = Language.of(s.course.language);
    return SurfaceBox(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s3,
        Dimens.s1,
        Dimens.s4,
      ),
      onTap: () => context.go('/beranda/kursus/${s.course.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.course.name,
                      style: t.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text('${lang.name} · ${s.total} kata', style: t.bodySmall),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Menu pembelajaran',
                icon: const Icon(Icons.more_vert),
                onSelected: (v) async {
                  switch (v) {
                    case 'ubah':
                      await renameCourse(context, ref, s.course);
                    case 'bagikan':
                      await shareCourse(context, ref, s.course);
                    case 'hapus':
                      await deleteCourse(context, ref, s.course, s.total);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'ubah', child: Text('Ubah nama')),
                  PopupMenuItem(value: 'bagikan', child: Text('Bagikan')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          const SizedBox(height: Dimens.s3),
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s3),
            child: ThinProgress(value: s.progress),
          ),
          const SizedBox(height: Dimens.s2),
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.memorized} dari ${s.total} sudah hafal',
                    style: t.bodySmall,
                  ),
                ),
                if (s.due > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule, size: 16, color: c.primary),
                      const SizedBox(width: Dimens.s1),
                      Text(
                        '${s.due} waktunya diulas',
                        style: t.bodySmall?.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
