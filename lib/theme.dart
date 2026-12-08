import 'package:flutter/material.dart';

/// Palet warna yang sama dengan situs web WrapUp (templates/base.html).
class WrapUpColors {
  static const navy = Color(0xFF001F3F);
  static const green = Color(0xFF00804C);
  static const leaf = Color(0xFF74C365);
  static const lime = Color(0xFFDBE64C);
  static const cream = Color(0xFFF6F7ED);
}

const _ink = Color(0xFF262626);

/// Pindah halaman tanpa animasi.
class _InstantTransitions extends PageTransitionsBuilder {
  const _InstantTransitions();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

ThemeData buildWrapUpTheme() {
  // Komponen bawaan (dialog, spinner, tarik-refresh, menu) memakai warna ini di
  // semua modul, supaya tidak ada rona hijau bawaan Material.
  final scheme = ColorScheme.fromSeed(
    seedColor: WrapUpColors.green,
    primary: _ink,
    secondary: WrapUpColors.green,
    tertiary: WrapUpColors.lime,
    surface: Colors.white,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: const Color(0xFFF6F8F6),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',
    splashFactory: InkRipple.splashFactory,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _InstantTransitions(),
      },
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        color: _ink,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _ink,
      refreshBackgroundColor: Color(0xFFF1FF62),
      strokeCap: StrokeCap.round,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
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
