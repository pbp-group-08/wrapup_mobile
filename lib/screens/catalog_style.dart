import 'package:flutter/material.dart';

import 'catalog_page.dart';
import 'groupbuy_page.dart';
import 'login_page.dart';
import 'needs_page.dart';
import 'suppliers_page.dart';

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

/// AppBar Figma dengan logo (ketuk untuk membuka drawer) dan akun di kanan.
PreferredSizeWidget catalogAppBar(
  BuildContext context, {
  required String? username,
  VoidCallback? onAfterLogin,
}) {
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 52,
    titleSpacing: 20,
    title: Builder(
      builder: (ctx) => InkWell(
        key: const ValueKey('catalog_brand'),
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          final scaffold = Scaffold.maybeOf(ctx);
          if (scaffold?.hasDrawer ?? false) scaffold!.openDrawer();
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/logo-mark.png', height: 28),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WRAP UP!',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    color: CatalogColors.ink,
                    fontSize: 17,
                    height: 18 / 17,
                    letterSpacing: -0.65,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Eco Packaging Hub',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 9,
                    height: 13 / 9,
                    fontWeight: FontWeight.w700,
                    color: CatalogColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      if (username == null)
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            textStyle: const TextStyle(
              fontFamily: catalogFont,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
            );
            onAfterLogin?.call();
          },
          child: const Text('Log In'),
        )
      else
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
            );
            onAfterLogin?.call();
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (MediaQuery.sizeOf(context).width >= 400)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: Text(
                      username,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: catalogFont,
                        color: Colors.black,
                        fontSize: 12,
                        letterSpacing: -0.48,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              CircleAvatar(
                radius: 18,
                backgroundColor: CatalogColors.ink,
                foregroundColor: Colors.white,
                child: Text(
                  username.isEmpty ? '?' : username[0].toUpperCase(),
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(width: 20),
    ],
  );
}

/// Tab bar bawah sesuai Figma dengan tab Katalog aktif.
class CatalogNavBar extends StatelessWidget {
  /// true di halaman daftar katalog, supaya tab Katalog tidak reload halaman yang sama.
  final bool atList;

  const CatalogNavBar({super.key, this.atList = false});

  void _open(BuildContext context, Widget page) => Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => page),
    (_) => false,
  );

  @override
  Widget build(BuildContext context) {
    Widget item(String label, String icon, Widget? Function() page) {
      final active = label == 'Katalog';
      final color = active ? CatalogColors.ink : CatalogColors.muted;
      return Expanded(
        child: InkWell(
          onTap: () {
            final target = page();
            if (target != null) _open(context, target);
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? CatalogColors.navActiveBg : null,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Image.asset(
                  'assets/groupbuy/$icon.png',
                  width: 21,
                  height: 21,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: catalogFont,
                  color: color,
                  fontSize: 10,
                  height: 1.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      shape: const Border(top: BorderSide(color: Color(0xFFECEFEC))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
            child: Row(
              children: [
                item(
                  'Katalog',
                  'tab-katalog',
                  () => atList ? null : const CatalogPage(),
                ),
                item('Patungan', 'tab-patungan', () => const GroupbuyPage()),
                item('Supplier', 'tab-supplier', () => const SuppliersPage()),
                item('Kebutuhan', 'tab-kebutuhan', () => const NeedsPage()),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
