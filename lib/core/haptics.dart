import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';

/// Getar halus yang bisa dimatikan di Pengaturan.
abstract final class Haptics {
  static bool _on(BuildContext context) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(settingsProvider).value?.haptics ??
      true;

  /// Kartu dibalik, kartu dipilih, atau kata dipindah.
  static void tick(BuildContext context) {
    if (_on(context)) HapticFeedback.selectionClick();
  }

  /// Hasil jawaban. Salah terasa sedikit lebih kuat daripada benar.
  static void answer(BuildContext context, {required bool correct}) {
    if (!_on(context)) return;
    correct ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact();
  }
}
