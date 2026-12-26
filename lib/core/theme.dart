import 'package:flutter/material.dart';

class AppColors {
  static const Color bgTopLeft = Color(0xFFFFFFFF);
  static const Color bgBottomRight = Color(0xFFE4ECFF);
  static const Color scaffoldFallback = Color(0xFFF3F7FF);

  static const Color navy = Color(0xFF1E2A4A);
  static const Color navyDark = Color(0xFF111930);
  static const Color navyMuted = Color(0xFF5B6784);

  static const Color orange = Color(0xFFFF5A36);
  static const Color orangeDark = Color(0xFFD63D1C);

  static const Color card = Color(0xFFFFFFFF);
  static const Color cardEdge = Color(0xFFD6E2FF);
  static const Color gridLine = Color(0xFFE1EAFF);
  static const Color gridCell = Color(0xFFF8FAFF);

  static const Color starGold = Color(0xFFFFB800);
  static const Color starGoldDark = Color(0xFFD99400);
  static const Color starEmpty = Color(0xFFD9E2F5);

  static const Color success = Color(0xFF16A34A);
  static const Color successDark = Color(0xFF117A37);
  static const Color error = Color(0xFFEF4444);
  static const Color errorDark = Color(0xFFB91C1C);

  static const Color lockedBg = Color(0xFFE6ECF8);
  static const Color lockedEdge = Color(0xFFC5D0E6);
  static const Color lockedText = Color(0xFF8C99B5);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgTopLeft, bgBottomRight],
  );
}

class AppFonts {
  static TextStyle luckiestGuy({
    Color? color,
    double? fontSize,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
    Paint? foreground,
  }) =>
      TextStyle(
        fontFamily: 'LuckiestGuy',
        color: color,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        height: height,
        shadows: shadows,
        foreground: foreground,
      );

  static TextStyle fredoka({
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
  }) =>
      TextStyle(
        fontFamily: 'Fredoka',
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: height,
        shadows: shadows,
      );
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.scaffoldFallback,
      colorScheme: const ColorScheme.light(
        primary: AppColors.orange,
        onPrimary: Colors.white,
        secondary: AppColors.navy,
        onSecondary: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.navy,
        error: AppColors.error,
        onError: Colors.white,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Fredoka',
        bodyColor: AppColors.navy,
        displayColor: AppColors.navy,
      ),
    );
  }
}
