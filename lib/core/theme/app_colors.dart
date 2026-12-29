import 'package:material_ui/material_ui.dart';

/// Satu-satunya tempat kode warna ditulis (bagian 13).
class HafalinColors extends ThemeExtension<HafalinColors> {
  const HafalinColors({
    required this.background,
    required this.surface,
    required this.fill,
    required this.text,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.error,
    required this.warning,
    required this.border,
  });

  final Color background;
  final Color surface;

  /// Latar kontrol: pilihan segmen, kotak ketik, dan tombol tenang.
  final Color fill;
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

  /// Garis pemisah tipis.
  final Color border;

  static const light = HafalinColors(
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    fill: Color(0xFFE5E5EC),
    text: Color(0xFF111113),
    textSecondary: Color(0xFF636369),
    primary: Color(0xFF005CD0),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF156A30),
    error: Color(0xFFBE0F1B),
    warning: Color(0xFF854B00),
    border: Color(0xFFDCDCE2),
  );

  static const dark = HafalinColors(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    fill: Color(0xFF2C2C30),
    text: Color(0xFFF7F7FA),
    textSecondary: Color(0xFFA3A3AB),
    primary: Color(0xFF3B96FF),
    onPrimary: Color(0xFF00142E),
    success: Color(0xFF32D05C),
    error: Color(0xFFFF6B63),
    warning: Color(0xFFFFB340),
    border: Color(0xFF34343A),
  );

  /// Kartu kategori di Menu Pembelajaran. Sama di kedua tema.
  static const brandTop = Color(0xFF2F86F6);
  static const brandBottom = Color(0xFF0A5FD8);
  static const onBrand = Color(0xFFFFFFFF);
  static const brandGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandTop, brandBottom],
  );

  /// Warna ikon menu, seperti ikon di Setelan iPhone. Hanya pembeda menu,
  /// bukan arti benar atau salah.
  /// QR sambungan, sama di tema terang dan gelap.
  static const qrLight = Color(0xFFFFFFFF);
  static const qrDark = Color(0xFF000000);

  static const tileBlue = Color(0xFF0A7AFF);
  static const tileGreen = Color(0xFF2FA84F);
  static const tileOrange = Color(0xFFF08700);
  static const tilePurple = Color(0xFF9A4FD8);
  static const tilePink = Color(0xFFEB3A62);
  static const tileTeal = Color(0xFF1E9DB3);
  static const tileIndigo = Color(0xFF5856D6);
  static const tileYellow = Color(0xFFDB9A00);
  static const tileGray = Color(0xFF85858C);

  /// Penanda pilihan segmen di tema gelap.
  static const segmentThumbDark = Color(0xFF5E5E66);
  static const onTile = Color(0xFFFFFFFF);

  /// Lapisan tipis warna arti (latar pesan benar/salah/hampir).
  Color tint(Color c) => c.withValues(alpha: 0.12);

  @override
  HafalinColors copyWith({
    Color? background,
    Color? surface,
    Color? fill,
    Color? text,
    Color? textSecondary,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? error,
    Color? warning,
    Color? border,
  }) => HafalinColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    fill: fill ?? this.fill,
    text: text ?? this.text,
    textSecondary: textSecondary ?? this.textSecondary,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    success: success ?? this.success,
    error: error ?? this.error,
    warning: warning ?? this.warning,
    border: border ?? this.border,
  );

  @override
  HafalinColors lerp(HafalinColors? other, double t) {
    if (other == null) return this;
    return HafalinColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

extension HafalinColorsX on BuildContext {
  HafalinColors get colors => Theme.of(this).extension<HafalinColors>()!;
}
