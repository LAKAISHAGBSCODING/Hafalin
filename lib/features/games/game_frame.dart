import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

/// Kerangka permainan: tutup, judul, progres, isi, dan tombol di bawah.
class GameFrame extends StatelessWidget {
  const GameFrame({
    super.key,
    required this.title,
    required this.done,
    required this.total,
    required this.child,
    this.bottom,
  });

  final String title;
  final int done;
  final int total;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Keluar',
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Text(title),
      actions: [
        if (total > 0)
          Padding(
            padding: const EdgeInsets.only(right: Dimens.s5),
            child: Text(
              '$done/$total',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    ),
    body: Column(
      children: [
        if (total > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s1,
              Dimens.s5,
              0,
            ),
            child: ThinProgress(value: done / total, height: 4),
          ),
        Expanded(child: child),
      ],
    ),
    bottomNavigationBar: bottom == null
        ? null
        : BottomBar(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(Dimens.s4),
                child: bottom,
              ),
            ),
          ),
  );
}

/// Akhir permainan: ringkasan dan kata yang tadi sempat salah.
class GameEnd extends StatelessWidget {
  const GameEnd({
    super.key,
    required this.title,
    required this.message,
    required this.missed,
  });

  final String title;
  final String message;

  /// Baris "arti – kata" yang sempat salah.
  final List<String> missed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Appear(
      child: ListView(
        padding: const EdgeInsets.all(Dimens.s5),
        children: [
          const SizedBox(height: Dimens.s6),
          Icon(Icons.check_circle_rounded, size: 72, color: c.success),
          const SizedBox(height: Dimens.s4),
          Text(title, style: t.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: Dimens.s2),
          Text(
            message,
            style: t.bodyLarge?.copyWith(color: c.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (missed.isNotEmpty) ...[
            const SizedBox(height: Dimens.s6),
            const SectionLabel('Sempat salah'),
            ListGroup(
              indent: Dimens.s4,
              children: [
                for (final line in missed)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Dimens.s4),
                    child: Text(line, style: t.bodyLarge),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Dua tombol di bawah layar akhir.
class GameEndActions extends StatelessWidget {
  const GameEndActions({super.key, required this.onAgain});
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => Navigator.maybePop(context),
          child: const Text('Selesai'),
        ),
      ),
      const SizedBox(width: Dimens.s3),
      Expanded(
        child: FilledButton(onPressed: onAgain, child: const Text('Main lagi')),
      ),
    ],
  );
}
