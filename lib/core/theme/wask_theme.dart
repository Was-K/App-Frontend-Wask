import 'package:flutter/material.dart';

class WaskColors {
  static const Color background = Color(0xFF07080B);
  static const Color surface = Color(0xFF13151B);
  static const Color surfaceHigh = Color(0xFF1C1F27);
  static const Color border = Color(0x1FFFFFFF);
  static const Color electricBlue = Color(0xFF1F7BFF);
  static const Color energyOrange = Color(0xFFFF6A3D);
  static const Color success = Color(0xFF2ECC71);
  static const Color warning = Color(0xFFFFB020);
  static const Color danger = Color(0xFFFF4D4F);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA3A8B5);
}

class WaskTheme {
  static ThemeData get darkTheme {
    final radius = BorderRadius.circular(14);
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: WaskColors.background,
      primaryColor: WaskColors.electricBlue,
      colorScheme: const ColorScheme.dark(
        primary: WaskColors.electricBlue,
        secondary: WaskColors.energyOrange,
        surface: WaskColors.surface,
        error: WaskColors.danger,
        onPrimary: WaskColors.primaryText,
        onSurface: WaskColors.primaryText,
      ),
      cardColor: WaskColors.surface,
      dividerColor: WaskColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: WaskColors.background,
        foregroundColor: WaskColors.primaryText,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: WaskColors.primaryText,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: WaskColors.surface,
        indicatorColor: WaskColors.electricBlue.withOpacity(0.18),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: WaskColors.surfaceHigh,
        contentTextStyle: const TextStyle(color: WaskColors.primaryText),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: WaskColors.surface,
        selectedColor: WaskColors.electricBlue.withOpacity(0.22),
        side: const BorderSide(color: WaskColors.border),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: WaskColors.primaryText,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: TextStyle(color: WaskColors.secondaryText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WaskColors.surface,
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: WaskColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: WaskColors.electricBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: WaskColors.danger),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: Colors.white38),
        labelStyle: const TextStyle(color: WaskColors.secondaryText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: WaskColors.primaryText,
          side: const BorderSide(color: Color(0x30FFFFFF)),
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: WaskColors.electricBlue,
          foregroundColor: WaskColors.primaryText,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
