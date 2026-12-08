import 'dart:async';

import 'package:flutter/material.dart';

import 'catalog_page.dart';
import 'groupbuy_page.dart';
import 'login_page.dart';
import 'needs_page.dart';
import 'suppliers_page.dart';

/// Gaya modul Patungan, mengikuti halaman mobile di Figma. Dipakai hanya oleh modul ini.
class GroupbuyColors {
  static const ink = Color(0xFF262626);
  static const muted = Color(0xFF62696B);
  static const lime = Color(0xFFF1FF62);
  static const blue = Color(0xFF3F93CC);
  static const red = Color(0xFFB42318);
  static const line = Color(0xFFDDDFDD);
}

const groupbuyFont = 'PlusJakartaSans';

/// Kurva animasi modul ini.
const groupbuyEaseOut = Cubic(0.23, 1, 0.32, 1);
const groupbuyEaseInOut = Cubic(0.77, 0, 0.175, 1);

/// Muncul pelan sekali saat pertama dibangun. [scaleFrom] di bawah 1 menambah sedikit zoom,
/// yang dilewati kalau pengguna mematikan animasi di HP-nya.
class FadeIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double scaleFrom;

  const FadeIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 150),
    this.scaleFrom = 1,
  });

  @override
  Widget build(BuildContext context) {
    final from = MediaQuery.disableAnimationsOf(context) ? 1.0 : scaleFrom;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: groupbuyEaseOut,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: from == 1
            ? child
            : Transform.scale(scale: from + (1 - from) * t, child: child),
      ),
    );
  }
}

/// Tinggi isi kartu berubah halus saat baris atau tombol muncul dan hilang.
class SmoothSize extends StatelessWidget {
  final Widget child;

  const SmoothSize({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: groupbuyEaseOut,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

ThemeData groupbuyTheme(BuildContext context) {
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: groupbuyFont,
    fontWeight: FontWeight.w800,
    fontSize: 14,
  );
  final base = Theme.of(context);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(fontFamily: groupbuyFont)
        .copyWith(
          // Teks isian field berukuran 13 seperti di Figma.
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: groupbuyFont,
            fontSize: 13,
          ),
        ),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: groupbuyFont),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: GroupbuyColors.ink,
      surfaceTintColor: Colors.white,
      centerTitle: false,
      titleSpacing: 4,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: GroupbuyColors.ink,
        foregroundColor: Colors.white,
        shape: pill,
        minimumSize: const Size(0, 48),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: GroupbuyColors.ink,
        side: const BorderSide(color: GroupbuyColors.ink),
        shape: pill,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        textStyle: label.copyWith(fontSize: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: border(GroupbuyColors.ink),
      enabledBorder: border(GroupbuyColors.ink),
      focusedBorder: border(GroupbuyColors.blue, 2),
    ),
  );
}

/// Kartu putih dengan garis tepi gradasi, seperti kartu di Figma.
class GlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  final double radius;
  final double border;
  final EdgeInsets padding;

  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 32,
    this.border = 3,
    this.padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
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
            GroupbuyColors.lime,
            Color(0xFF00A3FF),
            GroupbuyColors.lime,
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
        borderRadius: BorderRadius.circular(radius - border),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// AppBar dengan logo dan akun di kanan. Ketuk logo untuk membuka menu (kalau ada drawer).
PreferredSizeWidget groupbuyAppBar(
  BuildContext context, {
  required String? username,
  bool showName = false,
  bool loaded = true,
}) {
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 52,
    titleSpacing: 20,
    title: Builder(
      builder: (context) => InkWell(
        key: const ValueKey('brand'),
        onTap: () {
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold?.hasDrawer ?? false) scaffold!.openDrawer();
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/logo-mark.png', height: 29),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WRAP UP!',
                  style: TextStyle(
                    fontFamily: groupbuyFont,
                    color: GroupbuyColors.ink,
                    fontSize: 17,
                    height: 18 / 17,
                    letterSpacing: -0.65,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Eco Packaging Hub',
                  style: TextStyle(
                    fontFamily: groupbuyFont,
                    fontSize: 9,
                    height: 13 / 9,
                    fontWeight: FontWeight.w700,
                    color: GroupbuyColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      if (!loaded)
        const SizedBox.shrink()
      else if (username == null)
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            textStyle: const TextStyle(
              fontFamily: groupbuyFont,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          ),
          child: const Text('Log In'),
        )
      else ...[
        // Di HP sempit cukup avatar, supaya nama tidak menabrak logo.
        if (showName && MediaQuery.sizeOf(context).width >= 360)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                username,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: groupbuyFont,
                  color: Colors.black,
                  fontSize: 12,
                  letterSpacing: -0.48,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        CircleAvatar(
          radius: 19,
          backgroundColor: GroupbuyColors.ink,
          foregroundColor: Colors.white,
          child: Text(
            username.isEmpty ? '?' : username[0].toUpperCase(),
            style: const TextStyle(
              fontFamily: groupbuyFont,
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

/// Tab bar bawah sesuai Figma. Tab Patungan aktif, kecuali di Beranda.
class GroupbuyNavBar extends StatelessWidget {
  /// true di halaman daftar, supaya tab Patungan tidak memuat ulang halaman yang sama.
  final bool atList;

  /// true di Beranda: tidak ada tab yang aktif.
  final bool home;

  const GroupbuyNavBar({super.key, this.atList = false, this.home = false});

  void _open(BuildContext context, Widget page) => Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => page),
    (_) => false,
  );

  @override
  Widget build(BuildContext context) {
    Widget item(String label, String icon, Widget? Function() page) {
      final active = !home && label == 'Patungan';
      final color = active ? GroupbuyColors.ink : GroupbuyColors.muted;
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
                style: TextStyle(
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
                item('Katalog', 'tab-katalog', () => const CatalogPage()),
                item(
                  'Patungan',
                  'tab-patungan',
                  () => atList ? null : const GroupbuyPage(),
                ),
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

class GroupbuyFooter extends StatelessWidget {
  const GroupbuyFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      '© WrapUp · Eco Packaging Hub',
      style: TextStyle(
        color: Color(0xFF333333),
        fontSize: 12,
        letterSpacing: -0.36,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

/// Baris "‹ Semua Kampanye" di halaman detail dan form.
class GroupbuyBackRow extends StatelessWidget {
  const GroupbuyBackRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: () => Navigator.maybePop(context),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left, size: 20, color: GroupbuyColors.ink),
              SizedBox(width: 4),
              Text(
                'Semua Kampanye',
                style: TextStyle(
                  color: GroupbuyColors.ink,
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

class GroupbuyChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const GroupbuyChip({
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
        color: selected ? GroupbuyColors.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? GroupbuyColors.ink : GroupbuyColors.line,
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
                color: selected ? Colors.white : GroupbuyColors.ink,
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

OverlayEntry? _toast;

/// Pesan melayang di atas layar, bisa ditutup, tidak menggeser isi halaman.
void showMessage(BuildContext context, String message, {bool isError = false}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _toast?.remove();
  late final OverlayEntry entry;
  void dismiss() {
    if (!identical(_toast, entry)) return;
    _toast = null;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      isError: isError,
      onClose: dismiss,
      onDisposed: () {
        if (identical(_toast, entry)) _toast = null;
      },
    ),
  );
  _toast = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  final String message;
  final bool isError;
  final VoidCallback onClose;
  final VoidCallback onDisposed;

  const _Toast({
    required this.message,
    required this.isError,
    required this.onClose,
    required this.onDisposed,
  });

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  Timer? _timer;

  // Masuk dari atas dan keluar lewat jalan yang sama, keluarnya lebih cepat.
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    reverseDuration: const Duration(milliseconds: 180),
  )..forward();
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: groupbuyEaseOut,
    reverseCurve: groupbuyEaseOut.flipped,
  );

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), _close);
  }

  Future<void> _close() async {
    _timer?.cancel();
    await _controller.reverse();
    if (mounted) widget.onClose();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _curve.dispose();
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: widget.isError ? const Color(0xFFFFC5C5) : GroupbuyColors.lime,
      borderRadius: BorderRadius.circular(18),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.only(left: 18, right: 6),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  widget.message,
                  style: const TextStyle(
                    fontFamily: groupbuyFont,
                    color: GroupbuyColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: _close,
              icon: const Icon(Icons.close, size: 18),
              color: GroupbuyColors.ink,
            ),
          ],
        ),
      ),
    );
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 16,
      right: 16,
      child: FadeTransition(
        opacity: _curve,
        child: MediaQuery.disableAnimationsOf(context)
            ? card
            : SlideTransition(
                position: Tween(
                  begin: const Offset(0, -1),
                  end: Offset.zero,
                ).animate(_curve),
                child: card,
              ),
      ),
    );
  }
}
