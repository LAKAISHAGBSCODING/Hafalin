import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import 'practice_providers.dart';
import 'practice_setup_page.dart';

/// Latihan: daftar sederhana dengan ikon, nama, dan satu kalimat penjelasan.
class PracticeListPage extends ConsumerWidget {
  const PracticeListPage({super.key, required this.courseId});
  final int courseId;

  static const _info = {
    PracticeType.kilat: (
      Icons.bolt_outlined,
      'Jawab 4 Pilihan sebanyak mungkin dalam 60 detik.',
    ),
    PracticeType.artikel: (
      Icons.text_fields_outlined,
      'Pilih artikel der, die, atau das untuk kata benda.',
    ),
    PracticeType.dengar: (
      Icons.hearing_outlined,
      'Dengarkan suaranya, lalu ketik kata asingnya.',
    ),
    PracticeType.bandel: (
      Icons.report_gmailerrorred_outlined,
      'Latih lagi kata yang sering salah, dengan mode Ketik.',
    ),
    PracticeType.bebas: (
      Icons.tune_outlined,
      'Atur sendiri mode, arah, sumber, dan jumlah kata.',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avail = ref.watch(practiceAvailabilityProvider(courseId));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Latihan')),
      body: AsyncView(
        value: avail,
        onRetry: () => ref.invalidate(practiceAvailabilityProvider(courseId)),
        data: (a) => ListView(
          padding: EdgeInsets.fromLTRB(
            Dimens.s2,
            0,
            Dimens.s2,
            MediaQuery.paddingOf(context).bottom + Dimens.s6,
          ),
          children: [
            for (final type in PracticeType.values)
              _Tile(
                type: type,
                icon: _info[type]!.$1,
                description: type == PracticeType.kilat && a.kilatBest != null
                    ? '${_info[type]!.$2} Rekor: ${a.kilatBest}.'
                    : type == PracticeType.bandel && a.stubborn.isNotEmpty
                    ? '${a.stubborn.length} kata sering salah.'
                    : _info[type]!.$2,
                reason: a.reasons[type],
                onTap: () => type == PracticeType.kilat
                    ? context.push('/kilat/$courseId')
                    : context.push('/latihan/$courseId/${type.id}'),
                onQuickStart: type == PracticeType.kilat
                    ? null
                    : () => quickStartPractice(context, ref, courseId, type),
              ),
            Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: Text(
                'Latihan Bebas dan Kata Bandel bisa menaikkan kata ke Sudah '
                'Hafal (mode Ketik, Indonesia ke Bahasa Asing, tanpa Bantuan). '
                'Latihan tidak pernah menurunkan status.',
                style: t.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.type,
    required this.icon,
    required this.description,
    required this.reason,
    required this.onTap,
    required this.onQuickStart,
  });

  final PracticeType type;
  final IconData icon;
  final String description;
  final String? reason;
  final VoidCallback onTap;
  final VoidCallback? onQuickStart;

  @override
  Widget build(BuildContext context) {
    final enabled = reason == null;
    final c = context.colors;
    return ListTile(
      enabled: enabled,
      leading: Icon(icon),
      title: Text(type.label),
      subtitle: Text(
        enabled ? description : reason!,
        style: enabled ? null : TextStyle(color: c.textSecondary),
      ),
      trailing: enabled && onQuickStart != null
          ? IconButton(
              tooltip: 'Mulai dengan pilihan terakhir',
              icon: const Icon(Icons.play_arrow_rounded),
              color: c.primary,
              onPressed: onQuickStart,
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Latihan dalam bentuk kotak, ditampilkan langsung di Menu Pembelajaran
/// supaya cukup satu ketukan untuk mulai.
class PracticeGrid extends ConsumerWidget {
  const PracticeGrid({super.key, required this.courseId});
  final int courseId;

  static const _short = {
    PracticeType.kilat: 'Adu cepat',
    PracticeType.artikel: 'Tebak artikel',
    PracticeType.dengar: 'Dengar lalu ketik',
    PracticeType.bandel: 'Kata sering salah',
    PracticeType.bebas: '4 Pilihan, Bolak-Balik, dll.',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avail = ref.watch(practiceAvailabilityProvider(courseId));
    final a = avail.value;
    if (a == null) {
      return avail.hasError
          ? ErrorView(
              error: avail.error!,
              onRetry: () =>
                  ref.invalidate(practiceAvailabilityProvider(courseId)),
            )
          : const SizedBox(height: 120, child: LoadingView());
    }
    // Latihan yang belum bisa dipakai tetap terlihat, dengan alasannya.
    return LayoutBuilder(
      builder: (context, box) {
        const gap = Dimens.s2;
        final w = (box.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final type in PracticeType.values)
              SizedBox(
                width: type == PracticeType.bebas ? box.maxWidth : w,
                child: _GridTile(
                  icon: PracticeListPage._info[type]!.$1,
                  title: type == PracticeType.dengar
                      ? 'Dengar & Ketik'
                      : type.label,
                  subtitle: type == PracticeType.kilat && a.kilatBest != null
                      ? 'Rekor ${a.kilatBest}'
                      : type == PracticeType.bandel && a.stubborn.isNotEmpty
                      ? '${a.stubborn.length} kata'
                      : _short[type]!,
                  reason: a.reasons[type],
                  onTap: () => type == PracticeType.kilat
                      ? context.push('/kilat/$courseId')
                      : context.push('/latihan/$courseId/${type.id}'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? reason;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final enabled = reason == null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: SurfaceBox(
        radius: Dimens.controlRadius + 4,
        padding: const EdgeInsets.all(Dimens.s3),
        onTap: enabled ? onTap : () => showMessage(context, reason!),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(Dimens.controlRadius),
              ),
              child: Icon(icon, size: 20, color: c.primary),
            ),
            const SizedBox(width: Dimens.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    enabled ? subtitle : 'Belum tersedia',
                    style: t.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
