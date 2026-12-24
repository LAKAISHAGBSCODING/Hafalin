import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../domain/models.dart';
import '../../../domain/status_rules.dart';
import '../../../domain/word_view.dart';
import '../../../services/activity_tracker.dart';
import '../session_data.dart';

typedef AnswerHandler = Future<StatusChange?> Function(
  AnswerResult result, {
  required bool usedHint,
  CardMode? mode,
  Direction? direction,
  int? confusedWith,
});

/// Yang dibutuhkan setiap jenis kartu.
class CardEnv {
  const CardEnv({
    required this.data,
    required this.word,
    required this.repeat,
    required this.tracker,
    required this.onAnswered,
    required this.onNext,
    required this.onMnemonic,
  });

  final SessionData data;
  final WordData word;

  /// Pengulangan di akhir sesi.
  final bool repeat;
  final ActivityTracker tracker;

  /// Catat jawaban akhir (sekali per kartu).
  final AnswerHandler onAnswered;

  /// Pindah ke kartu berikutnya.
  final Future<void> Function() onNext;
  final Future<void> Function(String text) onMnemonic;
}

/// Kartu soal: permukaan solid tanpa garis tepi.
class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.child, this.accent});
  final Widget child;

  /// Garis tepi berwarna arti (benar/salah/hampir) setelah menjawab.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: Motion.of(context, Motion.appear),
      width: double.infinity,
      padding: const EdgeInsets.all(Dimens.s5),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Dimens.cardRadius),
        border: Border.all(color: accent ?? Colors.transparent, width: 2),
      ),
      child: child,
    );
  }
}

/// Teks kata di kartu, hal paling menonjol di layar. Ukurannya mengikuti
/// Pengaturan.
class CardWord extends ConsumerWidget {
  const CardWord(this.text, {super.key, this.rtl = false});
  final String text;
  final bool rtl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(
      settingsProvider.select((s) => s.value?.wordScale ?? 1),
    );
    return Text(
      text,
      textAlign: TextAlign.center,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      style: TextStyle(
        fontSize: Dimens.cardWord * scale,
        fontWeight: FontWeight.w700,
        color: context.colors.text,
        height: 1.2,
        letterSpacing: -0.5,
      ),
    );
  }
}

/// Pesan hasil dengan ikon dan teks, tidak hanya warna.
class Verdict extends StatelessWidget {
  const Verdict({super.key, required this.kind, required this.text});

  final VerdictKind kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (color, icon) = switch (kind) {
      VerdictKind.correct => (c.success, Icons.check_circle_outline),
      VerdictKind.wrong => (c.error, Icons.cancel_outlined),
      VerdictKind.almost => (c.warning, Icons.edit_outlined),
      VerdictKind.info => (c.textSecondary, Icons.info_outline),
    };
    return Appear(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: Dimens.s3,
          vertical: Dimens.s2,
        ),
        decoration: BoxDecoration(
          color: c.tint(color),
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: Dimens.s2),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum VerdictKind { correct, wrong, almost, info }

/// Label kecil "Ulangi" untuk pengulangan di akhir sesi.
class RepeatTag extends StatelessWidget {
  const RepeatTag({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Dimens.s2),
    child: Text(
      'Ulangi · hanya latihan',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}
