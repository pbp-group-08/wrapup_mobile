import 'package:flutter/material.dart';

/// Palet warna yang sama dengan situs web WrapUp (templates/base.html).
class WrapUpColors {
  static const navy = Color(0xFF001F3F);
  static const green = Color(0xFF00804C);
  static const leaf = Color(0xFF74C365);
  static const lime = Color(0xFFDBE64C);
  static const cream = Color(0xFFF6F7ED);
}

ThemeData buildWrapUpTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: WrapUpColors.green,
    primary: WrapUpColors.navy,
    secondary: WrapUpColors.green,
    tertiary: WrapUpColors.lime,
    surface: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: WrapUpColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: WrapUpColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
