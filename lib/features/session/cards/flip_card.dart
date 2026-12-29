import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/device.dart';
import '../../../core/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/answer_keys.dart';
import '../../../domain/models.dart';
import '../word_info.dart';
import 'card_env.dart';

/// Kartu Bolak-Balik: tebak, balik, lalu pilih Lupa atau Ingat lewat
/// tombol atau dengan menggeser kartu. Kartu bisa
/// diketuk untuk dibalik bolak-balik sebanyak apa pun.
class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.env});
  final CardEnv env;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with TickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: Motion.flip,
  );
  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// Geseran sejauh ini dihitung sebagai jawaban.
  static const _threshold = 96.0;
  static const _fling = 700.0;
  bool _past = false;
  bool _flipped = false;
  bool _busy = false;

  @override
  void dispose() {
    _anim.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _flip() {
    widget.env.tracker.touch();
    Haptics.tick(context);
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

  void _dragUpdate(DragUpdateDetails d) {
    if (_busy) return;
    _slide.value += d.delta.dx;
    final past = _slide.value.abs() >= _threshold;
    if (past != _past) {
      _past = past;
      if (past) Haptics.tick(context);
    }
  }

  Future<void> _dragEnd(DragEndDetails d) async {
    if (_busy) return;
    final v = d.primaryVelocity ?? 0;
    final x = _slide.value;
    _past = false;
    // Lemparan cepat hanya dihitung kalau searah dengan geseran.
    final flung = v.abs() > _fling && v.sign == x.sign;
    final time = Motion.of(context, Motion.appear);
    if (x.abs() < _threshold && !flung) {
      await _slide.animateTo(0, duration: time, curve: Curves.easeOutCubic);
      return;
    }
    final right = x > 0;
    final width = MediaQuery.sizeOf(context).width;
    setState(() => _busy = true);
    await _slide.animateTo(
      right ? width * 1.2 : -width * 1.2,
      duration: time,
      curve: Curves.easeOut,
    );
    if (mounted) await _answer(right);
  }

  Future<void> _choose(bool remembered) async {
    if (_busy) return;
    setState(() => _busy = true);
    Haptics.tick(context);
    await _answer(remembered);
  }

  Future<void> _answer(bool remembered) async {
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
          WordInfoPanel(
            word: env.word,
            language: lang,
            showIndonesian: d == Direction.idToForeign,
          ),
        ],
      ),
    );

    return AnswerKeys(
      onEnter: _busy ? null : _flip,
      onLeft: _flipped && !_busy ? () => _choose(false) : null,
      onRight: _flipped && !_busy ? () => _choose(true) : null,
      child: Column(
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
                  onHorizontalDragUpdate: _flipped ? _dragUpdate : null,
                  onHorizontalDragEnd: _flipped ? _dragEnd : null,
                  onHorizontalDragCancel: _flipped
                      ? () => _dragEnd(DragEndDetails())
                      : null,
                  child: _SwipeFrame(
                    offset: _slide,
                    threshold: _threshold,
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
                ),
                const SizedBox(height: Dimens.s3),
                Text(
                  _flipped
                      ? hasKeyboard
                            ? 'Panah kanan kalau ingat, panah kiri kalau lupa'
                            : 'Geser ke kanan kalau ingat, ke kiri kalau lupa'
                      : 'Ketuk kartu untuk membalik',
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
                          label: const Text('Ingat'),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
      ),
    );
  }
}

/// Menggeser dan memiringkan kartu mengikuti jari, dengan label Ingat atau
/// Lupa yang makin jelas. Hanya memakai transform supaya ringan.
class _SwipeFrame extends StatelessWidget {
  const _SwipeFrame({
    required this.offset,
    required this.threshold,
    required this.child,
  });

  final Animation<double> offset;
  final double threshold;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: offset,
      child: RepaintBoundary(child: child),
      builder: (_, child) {
        final x = offset.value;
        final strength = (x.abs() / threshold).clamp(0.0, 1.0);
        final right = x > 0;
        final color = right ? c.success : c.error;
        return Transform.translate(
          offset: Offset(x, 0),
          child: Transform.rotate(
            angle: x / 2400,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                child!,
                if (strength > 0)
                  Positioned(
                    top: -10,
                    left: right ? Dimens.s4 : null,
                    right: right ? null : Dimens.s4,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: strength,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimens.s3,
                            vertical: Dimens.s1,
                          ),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            right ? 'Ingat' : 'Lupa',
                            style: TextStyle(
                              color: c.surface,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
