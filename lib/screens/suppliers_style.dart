import 'package:flutter/material.dart';

import '../widgets/wrapup_chrome.dart';

/// palet warna dan komponen visual modul pemasok dan autentikasi sesuai figma mobile.
class SupplierColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF6B6B6B);
  static const navMuted = Color(0xFF62696B);
  static const lime = Color(0xFFF1FF62);
  static const blueHeading = Color(0xFF3794D0);
  static const blue = Color(0xFF0193CC);
  static const badgeBlueBg = Color(0xFFD6EEFF);
  static const badgeBlueFg = Color(0xFF2180BE);
  static const badgeNeutralBg = Color(0xFFEBEBEB);
  static const red = Color(0xFFDB4A4A);
  static const line = Color(0xFFDDDFDD);
  static const navActiveBg = Color(0xFFE8F3B9);
}

const suppliersFont = 'PlusJakartaSans';

ThemeData suppliersTheme(BuildContext context) {
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: suppliersFont,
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
        .apply(fontFamily: suppliersFont)
        .copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: suppliersFont,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: SupplierColors.ink,
          ),
        ),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: suppliersFont),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: SupplierColors.ink,
      surfaceTintColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SupplierColors.ink,
        foregroundColor: Colors.white,
        shape: pill,
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: SupplierColors.ink,
        side: const BorderSide(color: SupplierColors.ink, width: 1),
        shape: pill,
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        textStyle: label,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(
        fontFamily: suppliersFont,
        color: SupplierColors.muted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(SupplierColors.ink),
      enabledBorder: border(SupplierColors.ink),
      focusedBorder: border(SupplierColors.blue, 1.8),
    ),
  );
}

/// dekorasi input pill atau area teks sesuai spesifikasi figma.
InputDecoration supplierFieldDecoration({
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
        ? const EdgeInsets.fromLTRB(14, 12, 14, 16)
        : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: border(SupplierColors.ink),
    enabledBorder: border(SupplierColors.ink),
    focusedBorder: border(SupplierColors.blue, 1.8),
  );
}

/// label field eksternal berwarna gelap di atas input sesuai figma.
class SupplierFieldLabel extends StatelessWidget {
  final String text;

  const SupplierFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: suppliersFont,
          color: SupplierColors.ink,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// kartu putih dengan garis tepi gradasi biru-lime sesuai figma.
class SupplierGlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double border;
  final EdgeInsets padding;

  const SupplierGlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 28,
    this.border = 3,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(border),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0193CC),
            SupplierColors.lime,
            Color(0xFF00A3FF),
            SupplierColors.lime,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C200E4E),
            offset: Offset(4, 10),
            blurRadius: 8,
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius - border),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// appbar bersama wrapup dengan tombol menu kiri atas dan status akun di kanan.
PreferredSizeWidget suppliersAppBar(
  BuildContext context, {
  required String? username,
  bool showName = true,
  bool loaded = true,
  bool showLoginButton = true,
  VoidCallback? onAfterLogin,
}) => wrapUpAppBar(
  context,
  username: username,
  showName: showName,
  loaded: loaded && (showLoginButton || username != null),
  onAfterLogin: onAfterLogin,
);

/// bilah navigasi bawah bersama wrapup dengan tab aktif pemasok.
class SupplierNavBar extends StatelessWidget {
  final bool atList;

  const SupplierNavBar({super.key, this.atList = false});

  @override
  Widget build(BuildContext context) =>
      WrapUpNavBar(activeTab: WrapUpTab.suppliers, atList: atList);
}

/// chip filter berbentuk pil sesuai desain figma.
class SupplierChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SupplierChip({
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
        color: selected ? SupplierColors.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? SupplierColors.ink : SupplierColors.line,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: suppliersFont,
                color: selected ? Colors.white : SupplierColors.ink,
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

/// baris tombol kembali dengan ikon panah kiri sesuai gaya figma.
class SupplierBackRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const SupplierBackRow({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap ?? () => Navigator.maybePop(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '‹',
                style: TextStyle(
                  fontFamily: suppliersFont,
                  color: SupplierColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: suppliersFont,
                  color: SupplierColors.ink,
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

/// lencana status verifikasi pemasok sesuai figma.
class SupplierVerifiedBadge extends StatelessWidget {
  final bool isVerified;
  final String? label;

  const SupplierVerifiedBadge({
    super.key,
    required this.isVerified,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isVerified
        ? SupplierColors.badgeBlueBg
        : SupplierColors.badgeNeutralBg;
    final fg = isVerified ? SupplierColors.badgeBlueFg : SupplierColors.ink;
    final text = label ?? (isVerified ? 'Terverifikasi' : 'Belum Verifikasi');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: suppliersFont,
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class SupplierFooter extends StatelessWidget {
  const SupplierFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      '© WrapUp · Eco Packaging Hub',
      style: TextStyle(
        fontFamily: suppliersFont,
        color: Color(0xFF333333),
        fontSize: 12,
        letterSpacing: -0.36,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

/// tampilkan pesan status melayang sesuai gaya figma.
void showSupplierSnackBar(
  BuildContext context,
  String message, {
  required bool isError,
}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: TextStyle(
          fontFamily: suppliersFont,
          color: isError ? Colors.white : SupplierColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      backgroundColor: isError ? SupplierColors.red : SupplierColors.lime,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
