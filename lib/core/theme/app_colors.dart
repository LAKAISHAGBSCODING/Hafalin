import 'dart:ui' show Color, lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Satu-satunya tempat kode warna ditulis (bagian 13).
class HafalinColors extends ThemeExtension<HafalinColors> {
  const HafalinColors({
    required this.background,
    required this.surface,
    required this.text,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.error,
    required this.warning,
    required this.border,
    required this.glassOpacity,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color textSecondary;

  /// Biru utama: hanya untuk aksi utama dan progres.
  final Color primary;
  final Color onPrimary;

  /// Benar / hafal.
  final Color success;

  /// Salah / keluar.
  final Color error;

  /// Bantuan / hampir.
  final Color warning;

  /// Garis tepi tipis 1 px.
  final Color border;

  /// Permukaan kaca 75-85% tidak tembus.
  final double glassOpacity;

  static const light = HafalinColors(
    background: Color(0xFFF3F7FD),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF10203A),
    textSecondary: Color(0xFF52637D),
    primary: Color(0xFF1F5FD6),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF177A4B),
    error: Color(0xFFC23434),
    warning: Color(0xFF8F5600),
    border: Color(0xFFDCE4F0),
    glassOpacity: 0.82,
  );

  static const dark = HafalinColors(
    background: Color(0xFF0C1524),
    surface: Color(0xFF16243A),
    text: Color(0xFFE8EFFA),
    textSecondary: Color(0xFF9DB0CC),
    primary: Color(0xFF7FB0FF),
    onPrimary: Color(0xFF0A1A33),
    success: Color(0xFF5FD39A),
    error: Color(0xFFFF8F8F),
    warning: Color(0xFFF2BE5C),
    border: Color(0xFF26385A),
    glassOpacity: 0.80,
  );

  /// Gradasi biru merek untuk aksi utama (Belajar Hari Ini, Hafalin).
  /// Sama di tema terang dan gelap; teks di atasnya selalu putih.
  static const brandTop = Color(0xFF3D7BF2);
  static const brandBottom = Color(0xFF1F5FD6);
  static const onBrand = Color(0xFFFFFFFF);
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandTop, brandBottom],
  );

  /// Lapisan tipis warna arti (latar pesan benar/salah/hampir).
  Color tint(Color c) => c.withValues(alpha: 0.12);

  Color get glass => surface.withValues(alpha: glassOpacity);

  @override
  HafalinColors copyWith({
    Color? background,
    Color? surface,
    Color? text,
    Color? textSecondary,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? error,
    Color? warning,
    Color? border,
    double? glassOpacity,
  }) => HafalinColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    textSecondary: textSecondary ?? this.textSecondary,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    success: success ?? this.success,
    error: error ?? this.error,
    warning: warning ?? this.warning,
    border: border ?? this.border,
    glassOpacity: glassOpacity ?? this.glassOpacity,
  );

  @override
  HafalinColors lerp(HafalinColors? other, double t) {
    if (other == null) return this;
    return HafalinColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      border: Color.lerp(border, other.border, t)!,
      glassOpacity: lerpDouble(glassOpacity, other.glassOpacity, t)!,
    );
  }
}

extension HafalinColorsX on BuildContext {
  HafalinColors get colors => Theme.of(this).extension<HafalinColors>()!;
}
