import 'package:flutter/material.dart';

/// Eeman blue on white, with dark readable text.
abstract final class AppColors {
  static const brand = Color(0xFF009FCC);
  static const forest = Color(0xFF009FCC);
  static const forest2 = Color(0xFFE6F7FC);
  static const leaf = Color(0xFF007CA0);
  static const leafDark = Color(0xFF007CA0);
  static const lime = Color(0xFFFFFFFF);
  static const cream = Color(0xFFF7FAFC);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF172A32);
  static const muted = Color(0xFF667B82);
  static const line = Color(0xFFDBEAF0);
  static const tangerine = Color(0xFF009FCC);
  static const berry = Color(0xFFEF4444);
  static const lemon = Color(0xFFB9E7F3);
  static const gold = Color(0xFFF59E0B);

  static const tintBerry = Color(0xFFFEE2E2);
  static const tintLeaf = Color(0xFFE6F7FC);
  static const tintOrange = Color(0xFFE6F7FC);
  static const tintLemon = Color(0xFFE6F7FC);
  static const tintLime = Color(0xFFE6F7FC);
  static const tintMint = Color(0xFFF2FAFC);
}

// Recolor the supplied cyan JPEG while keeping its white background white.
const logoBlueFilter = ColorFilter.matrix([
  1, 0, 0, 0, 0,
  0.37647, 0.62353, 0, 0, 0,
  0.2, 0, 0.8, 0, 0,
  0, 0, 0, 1, 0,
]);

/// "Elevation/Soft" and "Elevation/Float" effect styles.
abstract final class AppShadows {
  static const soft = [BoxShadow(color: Color(0x14009FCC), offset: Offset(0, 10), blurRadius: 24)];
  static const float = [BoxShadow(color: Color(0x47009FCC), offset: Offset(0, 18), blurRadius: 36, spreadRadius: -6)];
}

const kFont = 'PlusJakartaSans';

/// Typography helper. [lh] is a line height in pixels, like in Figma.
TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color c = AppColors.ink, double? ls, double? lh, TextDecoration? deco}) {
  return TextStyle(
    fontFamily: kFont,
    fontSize: size,
    fontWeight: w,
    color: c,
    letterSpacing: ls,
    height: lh == null ? null : lh / size,
    decoration: deco,
    decorationColor: c,
  );
}

abstract final class W {
  static const regular = FontWeight.w400;
  static const medium = FontWeight.w500;
  static const semi = FontWeight.w600;
  static const bold = FontWeight.w700;
  static const black = FontWeight.w800;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    primary: AppColors.forest,
    onPrimary: AppColors.white,
    secondary: AppColors.brand,
    onSecondary: AppColors.ink,
    surface: AppColors.cream,
    onSurface: AppColors.ink,
    error: AppColors.berry,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: kFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.leaf,
      selectionColor: Color(0x55009FCC),
      selectionHandleColor: AppColors.leaf,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.forest,
      contentTextStyle: ts(14, w: W.semi, c: AppColors.white),
      actionTextColor: AppColors.lime,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: ts(20, w: W.black),
      contentTextStyle: ts(14, c: AppColors.muted, lh: 21),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.leaf,
      inactiveTrackColor: AppColors.line,
      thumbColor: AppColors.white,
      overlayColor: Color(0x22009FCC),
      trackHeight: 4,
      rangeThumbShape: RoundRangeSliderThumbShape(enabledThumbRadius: 12, elevation: 3),
      showValueIndicator: ShowValueIndicator.never,
    ),
  );
}
