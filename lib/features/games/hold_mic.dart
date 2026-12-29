import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/language.dart';
import '../../services/speech_service.dart';
import '../../services/tts_service.dart';
import 'score_view.dart';

enum MicPhase {
  idle,

  /// Tombol sudah ditekan, mikrofon belum menyala.
  preparing,
  listening,

  /// Tombol sudah dilepas, hasilnya ditunggu.
  checking,
}

/// Satu tombol mikrofon: menahan berarti bicara, melepas berarti selesai.
class SpeechTurn extends ChangeNotifier {
  SpeechTurn(this._speech, this._tts);
  final SpeechService _speech;
  final TtsService _tts;

  static const barCount = 27;

  MicPhase phase = MicPhase.idle;

  /// Kata yang sudah tertangkap selagi bicara.
  String partial = '';

  /// Kenapa ucapan terakhir tidak bisa dinilai.
  String? problem;

  /// Keras suara terbaru, yang paling baru di akhir. Terpisah dari status
  /// lain, supaya yang digambar ulang hanya gelombangnya.
  final levels = ValueNotifier(List<double>.filled(barCount, 0));

  /// Belum ada suara masuk setelah beberapa saat.
  bool quiet = false;

  int _loud = 0;
  int _run = 0;
  bool _released = false;
  bool _disposed = false;
  Timer? _quietTimer;

  bool get active => phase != MicPhase.idle;

  /// Suara pengguna benar-benar masuk.
  bool get heard => _loud >= 3 || partial.isNotEmpty;

  void _set(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  /// Hasilnya null kalau tidak ada yang bisa dinilai; alasannya di [problem].
  Future<List<String>?> start(Language language) async {
    if (active) return null;
    final run = ++_run;
    _released = false;
    _loud = 0;
    levels.value = List.filled(barCount, 0);
    _set(() {
      phase = MicPhase.preparing;
      partial = '';
      problem = null;
      quiet = false;
    });
    // Suara contoh jangan ikut terdengar mikrofon.
    await _tts.stop();
    List<String>? result;
    SpeechProblem? failed;
    try {
      if (_released) throw const SpeechException(SpeechProblem.tooShort);
      result = await _speech.listen(
        language,
        onReady: () {
          if (run != _run || _released) return;
          _set(() => phase = MicPhase.listening);
          _quietTimer = Timer(const Duration(milliseconds: 2500), () {
            if (run == _run && !heard) _set(() => quiet = true);
          });
        },
        onPartial: (text) {
          if (run == _run) _set(() => partial = text);
        },
        onLevel: (v) {
          if (_disposed || run != _run || phase != MicPhase.listening) return;
          levels.value = [...levels.value.skip(1), v];
          if (v > 0.45 && ++_loud == 3) _set(() {});
        },
      );
    } on SpeechException catch (e) {
      failed = e.problem;
    }
    if (run != _run || _disposed) return null;
    _quietTimer?.cancel();
    _set(() {
      phase = MicPhase.idle;
      partial = '';
      if (failed != null) problem = speechMessage(failed, language);
    });
    return result;
  }

  void release() {
    if (!active || _released) return;
    _released = true;
    if (phase == MicPhase.listening) _set(() => phase = MicPhase.checking);
    _speech.stop();
  }

  void cancel() {
    _run++;
    _quietTimer?.cancel();
    _speech.cancel();
    _set(() {
      phase = MicPhase.idle;
      partial = '';
      problem = null;
    });
  }

  void fail(String message) => _set(() => problem = message);

  void clear() => _set(() => problem = null);

  @override
  void dispose() {
    _disposed = true;
    _run++;
    _quietTimer?.cancel();
    _speech.cancel();
    levels.dispose();
    super.dispose();
  }
}

/// Mikrofon yang ditahan selama bicara, dengan gelombang suara di atasnya.
class HoldMic extends StatelessWidget {
  const HoldMic({
    super.key,
    required this.turn,
    required this.onStart,
    this.left,
    this.right,
  });

  final SpeechTurn turn;
  final VoidCallback onStart;

  /// Tombol di kiri dan kanan mikrofon. Hilang selagi bicara.
  final Widget? left;
  final Widget? right;

  String get _status => switch (turn.phase) {
    MicPhase.idle => turn.problem ?? 'Tahan mikrofon, lalu bicara',
    MicPhase.preparing => 'Tunggu sebentar',
    MicPhase.listening when turn.heard =>
      'Suaramu terdengar. Lepas kalau sudah selesai',
    MicPhase.listening when turn.quiet =>
      'Belum terdengar. Bicara lebih dekat ke mikrofon',
    MicPhase.listening => 'Silakan bicara',
    MicPhase.checking => 'Menilai ucapanmu',
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: turn,
    builder: (context, _) {
      final c = context.colors;
      final t = Theme.of(context).textTheme;
      final on = turn.phase == MicPhase.listening;
      final color = on && turn.heard ? c.success : c.primary;
      Widget side(Widget? child) => Expanded(
        child: turn.active || child == null ? const SizedBox() : child,
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 32,
            child: !on
                ? null
                : turn.partial.isNotEmpty && !SpeechService.hasLevel
                ? Text(
                    turn.partial,
                    style: t.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : SpeechService.hasLevel
                ? RepaintBoundary(
                    child: CustomPaint(
                      size: const Size(220, 32),
                      painter: _WavePainter(turn.levels, color),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: Dimens.s1),
          Semantics(
            liveRegion: true,
            child: Text(
              _status,
              style: t.bodyMedium?.copyWith(
                color: on ? color : c.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: Dimens.s3),
          Row(
            children: [
              side(left),
              const SizedBox(width: Dimens.s4),
              Semantics(
                button: true,
                label: turn.active ? 'Selesai bicara' : 'Mulai bicara',
                // Pembaca layar tidak bisa menahan, jadi ketuk dua kali.
                onTap: turn.active ? turn.release : onStart,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (_) {
                      if (!turn.active) onStart();
                    },
                    onPointerUp: (_) => turn.release(),
                    onPointerCancel: (_) => turn.release(),
                    child: AnimatedScale(
                      scale: turn.active ? 1.08 : 1,
                      duration: Motion.of(context, Motion.press),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: turn.phase == MicPhase.checking
                              ? c.fill
                              : color,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          turn.phase == MicPhase.checking
                              ? Icons.hourglass_empty_rounded
                              : Icons.mic_rounded,
                          size: 34,
                          color: turn.phase == MicPhase.checking
                              ? c.textSecondary
                              : c.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Dimens.s4),
              side(right),
            ],
          ),
          const SizedBox(height: Dimens.s1),
        ],
      );
    },
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.source, this.color) : super(repaint: source);
  final ValueNotifier<List<double>> source;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final levels = source.value;
    final step = size.width / levels.length;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = step * 0.5;
    final middle = size.height / 2;
    for (final (i, v) in levels.indexed) {
      final half = 1 + v * (middle - 2);
      final x = step * (i + 0.5);
      canvas.drawLine(
        Offset(x, middle - half),
        Offset(x, middle + half),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}
