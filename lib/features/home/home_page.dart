import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/device.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';
import '../../domain/backup_reminder.dart';
import '../../domain/language.dart';
import '../course/course_actions.dart';
import '../settings/backup_actions.dart';
import '../sync/sync_controller.dart';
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
            if (courses.value?.isNotEmpty ?? false)
              const SliverToBoxAdapter(child: _SearchButton()),
            const SliverToBoxAdapter(child: _BackupBanner()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                Dimens.s6,
                Dimens.s5,
                Dimens.s2,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Pembelajaran', style: t.titleLarge),
                      ),
                    ),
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
              skipLoadingOnReload: true,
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

/// Ajakan mencadangkan data. Hanya muncul kalau sudah lama tidak dicadangkan.
class _BackupBanner extends ConsumerWidget {
  const _BackupBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    final list = ref.watch(courseSummariesProvider).value;
    if (s == null || list == null || list.isEmpty) {
      return const SizedBox.shrink();
    }
    final now = ref.watch(clockProvider)();
    const rule = BackupReminder();
    final synced = ref.watch(syncProvider.select((s) => s.connected));
    if (synced) return const SizedBox.shrink();
    final show = rule.shouldRemind(
      now: now,
      since: list
          .map((e) => e.course.createdAt)
          .reduce((a, b) => a.isBefore(b) ? a : b),
      memorized: list.fold(0, (sum, e) => sum + e.memorized),
      lastBackup: s.lastBackup,
      snoozedAt: s.backupSnoozed,
    );
    if (!show) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dimens.s5, Dimens.s4, Dimens.s5, 0),
      child: SurfaceBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cadangkan hafalanmu', style: t.titleSmall),
            const SizedBox(height: Dimens.s1),
            Text(
              '${rule.describe(s.lastBackup, now)}. Data hanya ada di $deviceName, '
              'jadi simpan filenya di Google Drive atau tempat lain.',
              style: t.bodySmall,
            ),
            const SizedBox(height: Dimens.s3),
            Wrap(
              spacing: Dimens.s2,
              runSpacing: Dimens.s2,
              children: [
                FilledButton(
                  onPressed: () => backupData(context, ref),
                  child: const Text('Cadangkan'),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(settingsProvider.notifier)
                      .set(
                        AppSettingsData.keyBackupSnoozed,
                        now.toIso8601String(),
                      ),
                  child: const Text('Nanti saja'),
                ),
              ],
            ),
          ],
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
        // Sama dengan ikon aplikasi.
        Image.asset(
          'assets/brand/logo.png',
          width: 36,
          height: 36,
          filterQuality: FilterQuality.medium,
          semanticLabel: 'Logo Hafalin',
        ),
        const SizedBox(width: Dimens.s3),
        Text(
          'Hafalin',
          style: TextStyle(
            color: c.text,
            fontSize: Dimens.pageTitle,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.9,
            height: 1,
          ),
        ),
      ],
    );
  }
}

/// Kotak cari yang membuka halaman Cari Kata.
class _SearchButton extends StatelessWidget {
  const _SearchButton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.s5),
      child: Material(
        color: c.fill,
        borderRadius: BorderRadius.circular(Dimens.controlRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/cari'),
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s3),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: c.textSecondary),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: Text(
                    'Cari kata',
                    style: TextStyle(fontSize: 17, color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dua huruf pertama nama bahasa di kotak berwarna. Warnanya tetap per bahasa.
class _LanguageBadge extends StatelessWidget {
  const _LanguageBadge(this.name);
  final String name;

  static const _colors = [
    HafalinColors.tileBlue,
    HafalinColors.tileOrange,
    HafalinColors.tileGreen,
    HafalinColors.tilePurple,
    HafalinColors.tilePink,
    HafalinColors.tileTeal,
    HafalinColors.tileIndigo,
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color:
            _colors[name.codeUnits.fold(0, (a, b) => a + b) % _colors.length],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        name.length < 2 ? name : name.substring(0, 2),
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          color: HafalinColors.onTile,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    ),
  );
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
              _LanguageBadge(lang.name),
              const SizedBox(width: Dimens.s3),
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
              IconButton(
                tooltip: 'Menu pembelajaran',
                icon: const Icon(Icons.more_horiz_rounded),
                onPressed: () =>
                    showCourseMenu(context, ref, s.course, s.total),
              ),
            ],
          ),
          const SizedBox(height: Dimens.s3),
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s3),
            child: s.total == 0
                ? const SizedBox()
                : ThinProgress(value: s.progress),
          ),
          if (s.total > 0) const SizedBox(height: Dimens.s2),
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.total == 0
                        ? 'Belum ada kata. Buka untuk menambahkan.'
                        : '${s.memorized} dari ${s.total} sudah hafal',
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
