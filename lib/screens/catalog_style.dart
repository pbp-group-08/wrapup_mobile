import 'package:flutter/material.dart';

import '../widgets/wrapup_chrome.dart';

/// Palet warna dan komponen visual modul Katalog Produk mengikuti desain Figma mobile.
class CatalogColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF62696B);
  static const lime = Color(0xFFF1FF62);
  static const blueHeading = Color(0xFF3794D0);
  static const blue = Color(0xFF0193CC);
  static const badgeBlueBg = Color(0xFFD6EEFF);
  static const badgeBlueFg = Color(0xFF2180BE);
  static const navActiveBg = Color(0xFFE8F3B9);
  static const red = Color(0xFFDB4A4A);
  static const line = Color(0xFFDDDFDD);
  static const softSurface = Color(0xFFF6F7F6);
}

const catalogFont = 'PlusJakartaSans';

ThemeData catalogTheme(BuildContext context) {
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: catalogFont,
    fontWeight: FontWeight.w800,
    fontSize: 12,
  );
  final base = Theme.of(context);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(fontFamily: catalogFont)
        .copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: catalogFont,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: CatalogColors.ink,
          ),
        ),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: catalogFont),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: CatalogColors.ink,
      surfaceTintColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: CatalogColors.ink,
        foregroundColor: Colors.white,
        shape: pill,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: CatalogColors.ink,
        side: const BorderSide(color: CatalogColors.ink, width: 1),
        shape: pill,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        textStyle: label,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(
        fontFamily: catalogFont,
        color: CatalogColors.muted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(CatalogColors.ink),
      enabledBorder: border(CatalogColors.ink),
      focusedBorder: border(CatalogColors.blue, 1.8),
    ),
  );
}

/// Dekorasi input berbentuk pill (atau rounded rectangle untuk multiline) sesuai Figma.
InputDecoration catalogFieldDecoration({
  required String hint,
  bool multiline = false,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final radius = BorderRadius.circular(multiline ? 18 : 999);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    contentPadding: multiline
        ? const EdgeInsets.fromLTRB(14, 12, 14, 14)
        : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: border(CatalogColors.ink),
    enabledBorder: border(CatalogColors.ink),
    focusedBorder: border(CatalogColors.blue, 1.8),
  );
}

/// Label field berwarna gelap di atas input sesuai Figma.
class CatalogFieldLabel extends StatelessWidget {
  final String text;

  const CatalogFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: catalogFont,
          color: CatalogColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Kartu dengan garis tepi gradasi biru-lime dan latar dalam halus sesuai Figma/web.
class CatalogGlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double border;
  final EdgeInsets padding;
  final bool tintedSurface;

  const CatalogGlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 30,
    this.border = 3,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    this.tintedSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final innerRadius = BorderRadius.circular(radius - border);
    final innerChild = Padding(padding: padding, child: child);
    return Container(
      padding: EdgeInsets.all(border),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0193CC),
            CatalogColors.lime,
            Color(0xFF00A3FF),
            CatalogColors.lime,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C200E4E),
            offset: Offset(2, 6),
            blurRadius: 8,
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: innerRadius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: tintedSurface
              ? BoxDecoration(
                  borderRadius: innerRadius,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFAFFE4),
                      Colors.white,
                      Color(0xFFEDF9FF),
                    ],
                    stops: [0.0, 0.52, 1.0],
                  ),
                )
              : null,
          child: onTap == null
              ? innerChild
              : InkWell(onTap: onTap, child: innerChild),
        ),
      ),
    );
  }
}

/// AppBar bersama WrapUp: tombol menu di kiri atas, logo, dan akun di kanan.
PreferredSizeWidget catalogAppBar(
  BuildContext context, {
  required String? username,
  bool showName = true,
  bool loaded = true,
  VoidCallback? onAfterLogin,
}) => wrapUpAppBar(
  context,
  username: username,
  showName: showName,
  loaded: loaded,
);

/// Tab bar bawah bersama sesuai Figma dengan tab Katalog aktif.
class CatalogNavBar extends StatelessWidget {
  /// true di halaman daftar katalog, supaya tab Katalog tidak reload halaman yang sama.
  final bool atList;

  const CatalogNavBar({super.key, this.atList = false});

  @override
  Widget build(BuildContext context) =>
      WrapUpNavBar(activeTab: WrapUpTab.catalog, atList: atList);
}

/// Baris kembali ("‹ Semua Produk") di halaman detail dan form.
class CatalogBackRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const CatalogBackRow({
    super.key,
    this.label = 'Semua Produk',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap ?? () => Navigator.maybePop(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chevron_left, size: 20, color: CatalogColors.ink),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: catalogFont,
                  color: CatalogColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip filter berbentuk pill sesuai Figma.
class CatalogChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const CatalogChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? CatalogColors.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? CatalogColors.ink : CatalogColors.line,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: catalogFont,
                color: selected ? Colors.white : CatalogColors.ink,
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogFooter extends StatelessWidget {
  const CatalogFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      '© WrapUp · Eco Packaging Hub',
      style: TextStyle(
        fontFamily: catalogFont,
        color: Color(0xFF333333),
        fontSize: 12,
        letterSpacing: -0.36,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

void showCatalogSnackBar(
  BuildContext context,
  String message, {
  required bool isError,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: catalogFont,
            color: isError ? Colors.white : CatalogColors.ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: isError ? CatalogColors.red : CatalogColors.lime,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
}
