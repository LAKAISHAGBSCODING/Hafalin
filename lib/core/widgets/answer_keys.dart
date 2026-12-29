import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../device.dart';

/// Tombol pintas keyboard untuk kartu: angka untuk memilih, Enter atau Spasi
/// untuk aksi utama, dan panah kiri/kanan. Tidak berpengaruh di HP.
class AnswerKeys extends StatefulWidget {
  const AnswerKeys({
    super.key,
    required this.child,
    this.onNumber,
    this.count = 0,
    this.onEnter,
    this.onLeft,
    this.onRight,
    this.autofocus = true,
  });

  final Widget child;

  /// Dipanggil dengan nomor pilihan mulai dari 0.
  final ValueChanged<int>? onNumber;
  final int count;
  final VoidCallback? onEnter;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;

  /// Mati kalau kartunya punya kotak ketik yang harus mendapat fokus.
  final bool autofocus;

  @override
  State<AnswerKeys> createState() => _AnswerKeysState();
}

class _AnswerKeysState extends State<AnswerKeys> {
  final _focus = FocusNode(debugLabel: 'AnswerKeys');

  static const _digits = [
    (LogicalKeyboardKey.digit1, LogicalKeyboardKey.numpad1),
    (LogicalKeyboardKey.digit2, LogicalKeyboardKey.numpad2),
    (LogicalKeyboardKey.digit3, LogicalKeyboardKey.numpad3),
    (LogicalKeyboardKey.digit4, LogicalKeyboardKey.numpad4),
  ];

  @override
  void initState() {
    super.initState();
    if (!hasKeyboard || !widget.autofocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!hasKeyboard) return widget.child;
    final number = widget.onNumber;
    final enter = widget.onEnter;
    final left = widget.onLeft;
    final right = widget.onRight;
    SingleActivator key(LogicalKeyboardKey k) =>
        SingleActivator(k, includeRepeats: false);
    return CallbackShortcuts(
      bindings: {
        if (number != null)
          for (var i = 0; i < widget.count && i < _digits.length; i++) ...{
            key(_digits[i].$1): () => number(i),
            key(_digits[i].$2): () => number(i),
          },
        if (enter != null) ...{
          key(LogicalKeyboardKey.enter): enter,
          key(LogicalKeyboardKey.numpadEnter): enter,
          key(LogicalKeyboardKey.space): enter,
        },
        key(LogicalKeyboardKey.arrowLeft): ?left,
        key(LogicalKeyboardKey.arrowRight): ?right,
      },
      child: Focus(focusNode: _focus, child: widget.child),
    );
  }
}
