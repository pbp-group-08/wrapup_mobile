import 'package:flutter/material.dart';

/// Token warna dan komponen bersama untuk modul Papan Kebutuhan sesuai desain Figma.
class NeedUiColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF6B6B6B);
  static const yellow = Color(0xFFF1FF62);
  static const blue = Color(0xFF3794D0);
  static const blueText = Color(0xFF2180BE);
  static const blueBg = Color(0xFFD6EEFF);
  static const chipBorder = Color(0xFFDDDFDD);
  static const danger = Color(0xFFD64646);
  static const heroStart = Color(0xFFEEFBC2);
  static const heroEnd = Color(0xFFC8E7F4);
}

/// Kartu putih berbingkai kuning khas desain Figma Papan Kebutuhan.
class NeedStyledCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const NeedStyledCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: NeedUiColors.yellow, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C200E4E),
            offset: Offset(4, 10),
            blurRadius: 4,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
      ),
    );
  }
}
