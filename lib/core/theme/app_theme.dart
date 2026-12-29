import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoPageTransitionsBuilder,
        CupertinoTextThemeData,
        CupertinoThemeData;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Ukuran, sudut, dan gerak (bagian 13).
class Dimens {
  static const cardRadius = 22.0;
  static const groupRadius = 16.0;
  static const controlRadius = 13.0;
  static const minTouch = 48.0;

  /// Jarak memakai kelipatan 4.
  static const s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0;
  static const s6 = 24.0, s8 = 32.0, s10 = 40.0;

  /// Kata di kartu 32-36.
  static const cardWord = 34.0;
  static const pageTitle = 32.0;
  static const body = 16.0;
  static const caption = 13.0;
}

class Motion {
  static const page = Duration(milliseconds: 220);
  static const appear = Duration(milliseconds: 140);
  static const press = Duration(milliseconds: 110);
  static const flip = Duration(milliseconds: 240);

  /// Hormati pengaturan kurangi animasi di HP.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;
}

class AppTheme {
  static const fontFamily = 'Inter';

  static ThemeData light() => _build(HafalinColors.light, Brightness.light);
  static ThemeData dark() => _build(HafalinColors.dark, Brightness.dark);

  static ThemeData _build(HafalinColors c, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.primary,
      onSecondary: c.onPrimary,
      error: c.error,
      onError: c.surface,
      surface: c.surface,
      onSurface: c.text,
      onSurfaceVariant: c.textSecondary,
      outline: c.border,
      outlineVariant: c.border,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.background,
      surfaceTint: c.surface,
    );

    // Font diterapkan ke setiap gaya, termasuk yang dipakai tombol dan judul,
    // supaya tidak ada teks yang jatuh ke font bawaan HP.
    final text = TextTheme(
      headlineMedium: TextStyle(
        fontSize: Dimens.pageTitle,
        fontWeight: FontWeight.w700,
        color: c.text,
        height: 1.2,
        letterSpacing: -0.7,
      ),
      titleLarge: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: c.text,
        letterSpacing: -0.4,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: c.text,
        letterSpacing: -0.3,
      ),
      titleSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: c.text,
        letterSpacing: -0.2,
      ),
      bodyLarge: TextStyle(
        fontSize: Dimens.body,
        color: c.text,
        height: 1.4,
        letterSpacing: -0.2,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        color: c.text,
        height: 1.4,
        letterSpacing: -0.15,
      ),
      bodySmall: TextStyle(
        fontSize: Dimens.caption,
        color: c.textSecondary,
        height: 1.35,
        letterSpacing: -0.1,
      ),
      labelLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      labelMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: c.textSecondary,
        letterSpacing: -0.1,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: c.textSecondary,
        letterSpacing: 0,
      ),
    ).apply(fontFamily: fontFamily);

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Dimens.controlRadius),
    );
    const minSize = Size(Dimens.minTouch, 50);

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.border,
      // Tanpa riak: umpan balik sentuhan memakai redup dan mengecil.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: c.textSecondary.withValues(alpha: 0.12),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: b,
        primaryColor: c.primary,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 17,
            color: c.text,
          ),
          dateTimePickerTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 22,
            color: c.text,
          ),
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
      ),
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleMedium,
        iconTheme: IconThemeData(color: c.primary),
        actionsIconTheme: IconThemeData(color: c.primary),
        systemOverlayStyle: b == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s5,
            vertical: Dimens.s3,
          ),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          backgroundColor: c.fill,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s4,
            vertical: Dimens.s3,
          ),
          side: BorderSide.none,
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        // Tombol sekunder: berlatar tipis supaya terlihat sebagai tombol,
        // bukan sekadar tulisan.
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          backgroundColor: c.primary.withValues(alpha: 0.12),
          disabledBackgroundColor: c.border.withValues(alpha: 0.5),
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s4,
            vertical: Dimens.s3,
          ),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(Dimens.minTouch, Dimens.minTouch),
          foregroundColor: c.primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Dimens.s4,
          vertical: Dimens.s4,
        ),
        hintStyle: TextStyle(color: c.textSecondary),
        labelStyle: TextStyle(color: c.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.cardRadius),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        // Lembar bawah selalu padat: isi di belakangnya tidak boleh tembus.
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        modalBarrierColor: Colors.black.withValues(alpha: 0.45),
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: c.textSecondary.withValues(alpha: 0.4),
        dragHandleSize: const Size(38, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: TextStyle(
          color: c.background,
          fontFamily: fontFamily,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.border,
        circularTrackColor: c.border,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primary,
        side: BorderSide.none,
        checkmarkColor: c.onPrimary,
        padding: const EdgeInsets.symmetric(
          horizontal: Dimens.s2,
          vertical: Dimens.s2,
        ),
        labelStyle: TextStyle(
          color: WidgetStateColor.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.text,
          ),
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
        ),
        shape: const StadiumBorder(),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.text,
        minTileHeight: 56,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _LightSlide(),
          TargetPlatform.windows: _LightSlide(),
          TargetPlatform.macOS: _LightSlide(),
          TargetPlatform.linux: _LightSlide(),
          // Geser dari tepi untuk kembali tetap jalan di iPhone.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// Pindah halaman yang ringan: halaman baru bergeser dari samping, halaman
/// lama diam. Hanya posisi yang berubah, tanpa pudar dan bayangan.
class _LightSlide extends PageTransitionsBuilder {
  const _LightSlide();

  static final _tween = Tween(begin: const Offset(1, 0), end: Offset.zero)
      .chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  Duration get transitionDuration => Motion.page;

  @override
  Duration get reverseTransitionDuration => Motion.page;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.disableAnimationsOf(context)
      ? child
      : SlideTransition(position: animation.drive(_tween), child: child);
}

/// Gulir memantul seperti iOS, tanpa cahaya di tepi.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: RangeMaintainingScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
