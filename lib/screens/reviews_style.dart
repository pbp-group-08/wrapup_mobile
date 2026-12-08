import 'package:flutter/material.dart';

import 'catalog_page.dart';
import 'groupbuy_page.dart';
import 'login_page.dart';
import 'needs_page.dart';
import 'suppliers_page.dart';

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

/// AppBar Figma: logo WRAP UP! (ketuk untuk buka drawer) + tombol Login / profil user di kanan
PreferredSizeWidget reviewsAppBar(
  BuildContext context, {
  required String? username,
  required VoidCallback onAfterLogin,
}) {
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 54,
    titleSpacing: 20,
    title: Builder(
      builder: (ctx) => InkWell(
        key: const ValueKey('reviews_brand'),
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          final scaffold = Scaffold.maybeOf(ctx);
          if (scaffold?.hasDrawer ?? false) scaffold!.openDrawer();
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/logo-mark.png', height: 29),
            const SizedBox(width: 8),
            const Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WRAP UP!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: reviewsFont,
                      color: ReviewColors.ink,
                      fontSize: 17,
                      height: 18 / 17,
                      letterSpacing: -0.65,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Eco Packaging Hub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: reviewsFont,
                      fontSize: 9,
                      height: 13 / 9,
                      fontWeight: FontWeight.w700,
                      color: ReviewColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      if (username == null)
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            textStyle: const TextStyle(
              fontFamily: reviewsFont,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
            );
            onAfterLogin();
          },
          child: const Text('Login'),
        )
      else ...[
        // Di layar kecil (< 360px) cukup tampilkan avatar agar username tidak menabrak logo.
        if (MediaQuery.sizeOf(context).width >= 360)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 115),
              child: Text(
                username,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: reviewsFont,
                  color: ReviewColors.ink,
                  fontSize: 12,
                  letterSpacing: -0.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        CircleAvatar(
          radius: 17,
          backgroundColor: ReviewColors.ink,
          foregroundColor: Colors.white,
          child: Text(
            username.isEmpty ? 'U' : username[0].toUpperCase(),
            style: const TextStyle(
              fontFamily: reviewsFont,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
      const SizedBox(width: 20),
    ],
  );
}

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

/// Bottom navigation bar Ulasan & Rating (tab Supplier aktif)
class ReviewsNavBar extends StatelessWidget {
  const ReviewsNavBar({super.key});

  void _open(BuildContext context, Widget page) => Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => page),
        (_) => false,
      );

  @override
  Widget build(BuildContext context) {
    Widget item(String label, String icon, Widget Function() page) {
      final active = label == 'Supplier';
      final color = active ? ReviewColors.ink : ReviewColors.muted;
      return Expanded(
        child: InkWell(
          onTap: () => _open(context, page()),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFE8F3B9) : null,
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
                  fontFamily: reviewsFont,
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            child: Row(
              children: [
                item('Katalog', 'tab-katalog', () => const CatalogPage()),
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
