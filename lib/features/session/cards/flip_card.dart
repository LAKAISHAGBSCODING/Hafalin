import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models.dart';
import '../word_info.dart';
import 'card_env.dart';

/// Kartu Bolak-Balik: tebak, balik, lalu pilih Lupa atau Lanjut. Kartu bisa
/// diketuk untuk dibalik bolak-balik sebanyak apa pun.
class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.env});
  final CardEnv env;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: Motion.flip,
  );
  bool _flipped = false;
  bool _busy = false;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _flip() {
    widget.env.tracker.touch();
    final toBack = _anim.value < 0.5 && _anim.status != AnimationStatus.forward;
    setState(() => _flipped = true);
    _anim.duration = Motion.of(context, Motion.flip);
    if (toBack) {
      // Sisi belakang berisi kata asing di arah Indonesia ke bahasa asing.
      if (widget.env.data.direction == Direction.idToForeign) {
        autoSpeak(context, widget.env.word.foreign, widget.env.data.language);
      }
      _anim.forward();
    } else {
      _anim.reverse();
    }
  }

  Future<void> _choose(bool remembered) async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.env.onAnswered(
      remembered ? AnswerResult.benar : AnswerResult.salah,
      usedHint: false,
    );
    await widget.env.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final d = env.data.direction;
    final lang = env.data.language;
    final t = Theme.of(context).textTheme;
    final c = context.colors;

    final front = QuestionCard(
      child: SizedBox(
        height: 220,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tebak dalam hati', style: t.bodySmall),
              const SizedBox(height: Dimens.s3),
              CardWord(
                env.word.prompt(d),
                rtl: lang.rtl && d == Direction.foreignToId,
              ),
            ],
          ),
        ),
      ),
    );
    final back = QuestionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardWord(
            env.word.answer(d),
            rtl: lang.rtl && d == Direction.idToForeign,
          ),
          const SizedBox(height: Dimens.s2),
          WordInfoPanel(word: env.word, language: lang),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s3,
              Dimens.s5,
              Dimens.s4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (env.repeat) const RepeatTag(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _flip,
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (_, _) {
                      final v = _anim.value;
                      final showBack = v >= 0.5;
                      final angle = showBack ? (1 - v) * pi : v * pi;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(angle),
                        child: showBack ? back : front,
                      );
                    },
                  ),
                ),
                const SizedBox(height: Dimens.s3),
                Text(
                  'Ketuk kartu untuk membalik',
                  textAlign: TextAlign.center,
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(Dimens.s4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: SafeArea(
            top: false,
            child: !_flipped
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _flip,
                      child: const Text('Balik'),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : () => _choose(false),
                          icon: Icon(Icons.close, color: c.error),
                          label: const Text('Lupa'),
                        ),
                      ),
                      const SizedBox(width: Dimens.s3),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : () => _choose(true),
                          icon: const Icon(Icons.check),
                          label: const Text('Lanjut'),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
