import 'package:flutter/material.dart';

import '../widgets/wrapup_chrome.dart';

class ReviewColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF62696B);
  static const lime = Color(0xFFF1FF62);
  static const blue = Color(0xFF0193CC);
  static const infoBg = Color(0xFFDDF4FF);
  static const infoText = Color(0xFF0177A8);
  static const star = Color(0xFFF5D000);
  static const starEmpty = Color(0xFFD9DCDD);
  static const danger = Color(0xFFDB4A4A);
  static const line = Color(0xFFDDDFDD);
  static const track = Color(0xFFE2E5E7);
}

const reviewsFont = 'PlusJakartaSans';

ThemeData reviewsTheme(BuildContext context) {
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: reviewsFont,
    fontWeight: FontWeight.w800,
    fontSize: 13,
  );
  final base = Theme.of(context);
  OutlineInputBorder border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: reviewsFont),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: reviewsFont),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ReviewColors.ink,
      surfaceTintColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ReviewColors.ink,
        foregroundColor: Colors.white,
        shape: pill,
        minimumSize: const Size(0, 46),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ReviewColors.ink,
        side: const BorderSide(color: ReviewColors.ink, width: 1.2),
        shape: pill,
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: label.copyWith(fontSize: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: border(ReviewColors.line),
      enabledBorder: border(ReviewColors.line),
      focusedBorder: border(ReviewColors.blue, 1.8),
    ),
  );
}

/// Kartu putih dengan border gradien biru-lime 
class ReviewsGlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double border;
  final EdgeInsets padding;

  const ReviewsGlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 24,
    this.border = 2.2,
    this.padding = const EdgeInsets.all(16),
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
            ReviewColors.lime,
            Color(0xFF00A3FF),
            ReviewColors.lime,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16200E4E),
            offset: Offset(2, 6),
            blurRadius: 10,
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

/// AppBar bersama WrapUp untuk modul Ulasan & Rating.
PreferredSizeWidget reviewsAppBar(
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

/// Chip filter berbentuk pil sesuai Figma ("Semua", "5 bintang", dst.)
class ReviewsChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const ReviewsChip({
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
        color: selected ? ReviewColors.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? ReviewColors.ink : ReviewColors.line,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: reviewsFont,
                color: selected ? Colors.white : ReviewColors.ink,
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

/// Bottom navigation bar Ulasan & Rating yang mendelegasikan ke [WrapUpNavBar].
class ReviewsNavBar extends StatelessWidget {
  final bool atList;

  const ReviewsNavBar({super.key, this.atList = false});

  @override
  Widget build(BuildContext context) => WrapUpNavBar(
    activeTab: WrapUpTab.reviews,
    atList: atList,
  );
}
