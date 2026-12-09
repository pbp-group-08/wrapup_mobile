import 'package:flutter/material.dart';

import 'wrapup_chrome.dart';

/// Token warna dan komponen bersama untuk modul Papan Kebutuhan sesuai desain Figma.
class NeedUiColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF62696B);
  static const yellow = Color(0xFFF1FF62);
  static const blue = Color(0xFF3794D0);
  static const blueBorder = Color(0xFF0193CC);
  static const blueText = Color(0xFF2180BE);
  static const blueBg = Color(0xFFD6EEFF);
  static const navActiveBg = Color(0xFFE8F3B9);
  static const chipBorder = Color(0xFFDDDFDD);
  static const danger = Color(0xFFDB4A4A);
  static const heroStart = Color(0xFFEEFBC2);
  static const heroEnd = Color(0xFFC8E7F4);
}

const needFont = 'PlusJakartaSans';

/// Format angka bulat dengan pemisah ribuan titik (mis. 1500 -> "1.500").
String formatThousands(int value) {
  final isNegative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return isNegative ? '-${buffer.toString()}' : buffer.toString();
}

ThemeData needTheme(BuildContext context) {
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: needFont,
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
        .apply(fontFamily: needFont)
        .copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: needFont,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: NeedUiColors.ink,
          ),
        ),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: needFont),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: NeedUiColors.ink,
      surfaceTintColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NeedUiColors.ink,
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
        foregroundColor: NeedUiColors.ink,
        side: const BorderSide(color: NeedUiColors.ink, width: 1),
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
        fontFamily: needFont,
        color: NeedUiColors.muted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(NeedUiColors.ink),
      enabledBorder: border(NeedUiColors.ink),
      focusedBorder: border(NeedUiColors.blueBorder, 1.8),
    ),
  );
}

/// AppBar bersama WrapUp dengan tombol menu di kiri atas, logo, dan akun di kanan.
PreferredSizeWidget needAppBar(
  BuildContext context, {
  required String? username,
  VoidCallback? onAfterLogin,
  bool showName = true,
  bool loaded = true,
}) {
  return wrapUpAppBar(
    context,
    username: username,
    showName: showName,
    loaded: loaded,
  );
}

/// Tab bar bawah bersama WrapUp dengan tab Kebutuhan aktif.
class NeedNavBar extends StatelessWidget {
  /// true di halaman daftar kebutuhan, supaya tab Kebutuhan tidak reload halaman yang sama.
  final bool atList;

  const NeedNavBar({super.key, this.atList = false});

  @override
  Widget build(BuildContext context) {
    return WrapUpNavBar(activeTab: WrapUpTab.needs, atList: atList);
  }
}

/// Baris kembali ("‹ Papan Kebutuhan") di halaman detail dan form.
class NeedBackRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const NeedBackRow({
    super.key,
    this.label = 'Papan Kebutuhan',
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chevron_left, size: 20, color: NeedUiColors.ink),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: needFont,
                    color: NeedUiColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu putih dengan garis tepi gradasi biru-lime sesuai desain Figma.
class NeedStyledCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final double border;

  const NeedStyledCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    this.onTap,
    this.radius = 28,
    this.border = 3,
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
            NeedUiColors.yellow,
            Color(0xFF00A3FF),
            NeedUiColors.yellow,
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
        child: onTap == null
            ? innerChild
            : InkWell(onTap: onTap, child: innerChild),
      ),
    );
  }
}

enum NeedBadgeTone { outline, open, fulfilled }

/// Badge kapsul yang membungkus teks dengan aman agar tidak terpotong di layar kecil.
class NeedPillBadge extends StatelessWidget {
  final String label;
  final NeedBadgeTone tone;

  const NeedPillBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      NeedBadgeTone.outline => (
          Colors.white,
          NeedUiColors.ink,
          Border.all(color: NeedUiColors.ink, width: 1),
        ),
      NeedBadgeTone.open => (
          NeedUiColors.yellow,
          NeedUiColors.ink,
          null,
        ),
      NeedBadgeTone.fulfilled => (
          NeedUiColors.blueBg,
          NeedUiColors.blueText,
          null,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border,
      ),
      child: Text(
        label,
        softWrap: true,
        style: TextStyle(
          fontFamily: needFont,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

enum NeedButtonVariant { dark, yellow, outline, danger }

/// Tombol kapsul sesuai desain Figma Papan Kebutuhan.
class NeedPillButton extends StatelessWidget {
  final String label;
  final NeedButtonVariant variant;
  final VoidCallback? onPressed;
  final bool isLoading;

  const NeedPillButton({
    super.key,
    required this.label,
    this.variant = NeedButtonVariant.dark,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      NeedButtonVariant.dark => (
          NeedUiColors.ink,
          Colors.white,
          BorderSide.none,
        ),
      NeedButtonVariant.yellow => (
          NeedUiColors.yellow,
          NeedUiColors.ink,
          BorderSide.none,
        ),
      NeedButtonVariant.outline => (
          Colors.white,
          NeedUiColors.ink,
          const BorderSide(color: NeedUiColors.ink, width: 1),
        ),
      NeedButtonVariant.danger => (
          Colors.white,
          NeedUiColors.danger,
          const BorderSide(color: NeedUiColors.danger, width: 1),
        ),
    };

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          minimumSize: const Size(0, 40),
          shape: StadiumBorder(side: side),
        ),
        child: isLoading
            ? SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: fg,
                ),
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: needFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
      ),
    );
  }
}

void showNeedSnackBar(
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
            fontFamily: needFont,
            color: isError ? Colors.white : NeedUiColors.ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: isError ? NeedUiColors.danger : NeedUiColors.yellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
}
