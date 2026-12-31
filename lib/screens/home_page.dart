import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../widgets/wrapup_chrome.dart';
import 'catalog_page.dart';
import 'groupbuy_style.dart';
import 'login_page.dart';
import 'needs_page.dart';
import 'suppliers_page.dart';

const _softFill = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
);

const _body = Color(0xFF5A5A5A);

void _open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

/// Beranda, mengikuti frame "Beranda - sebelum/setelah login" di halaman mobile Figma.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final username = request.loggedIn
        ? request.jsonData['username']?.toString() ?? ''
        : null;
    final isSupplier = isSupplierSession(request);
    final theme = groupbuyTheme(context);

    return Theme(
      data: theme.copyWith(
        appBarTheme: theme.appBarTheme.copyWith(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          // Latar transparan dikira gelap, jadi jam dan baterai dipaksa gelap.
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
      ),
      child: Builder(
        builder: (context) => DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFFECFDC8),
                Color(0xFFDDF6CF),
                Color(0xFFC6E8E8),
                Color(0xFFE9FBCB),
              ],
              stops: [0, 0.3, 0.65, 1],
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: wrapUpAppBar(context, username: username, showName: true),
            bottomNavigationBar: const WrapUpNavBar(activeTab: WrapUpTab.home),
            body: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 10, bottom: 20),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Patungan Kemasan Ramah Lingkungan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: GroupbuyColors.ink,
                        fontSize: 26,
                        height: 1.2,
                        letterSpacing: -0.7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'Patungan beli kemasan ramah lingkungan, biar UMKM bisa '
                      'capai minimum order bareng-bareng.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _body,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _Carousel(),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          textStyle: const TextStyle(
                            fontFamily: groupbuyFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () => _open(
                          context,
                          username == null
                              ? const LoginPage(register: true)
                              : groupbuyHome(request),
                        ),
                        child: Text(
                          username == null
                              ? 'Mulai Sekarang'
                              : isSupplier
                              ? 'Kampanye Produk Saya'
                              : 'Lihat Patungan Beli',
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        onPressed: () => _open(
                          context,
                          username == null
                              ? const LoginPage()
                              : const CatalogPage(),
                        ),
                        child: Text(username == null ? 'Login' : 'Lihat Katalog'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Jelajahi Wrap Up  ↓',
                    style: TextStyle(
                      color: GroupbuyColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _Modules(isSupplier: isSupplier, groupbuy: groupbuyHome(request)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tiga slide yang bisa digeser; slide di kiri-kanan mengintip miring seperti di Figma.
class _Carousel extends StatefulWidget {
  const _Carousel();

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  static const _slides = [
    (
      'assets/branding/logo-mark.png',
      'Kemasan hijau untuk UMKM',
      'Bambu, kertas daur ulang, dan kraft',
    ),
    (
      'assets/groupbuy/tab-patungan.png',
      'Patungan bareng',
      'Gabung UMKM lain buat capai minimum order.',
    ),
    (
      'assets/groupbuy/tab-kebutuhan.png',
      'Belum ada di katalog?',
      'Posting kemasan yang kamu cari.',
    ),
  ];

  // Mulai jauh dari nol supaya bisa digeser ke dua arah.
  static const _start = 300;
  final _controller = PageController(
    initialPage: _start,
    viewportFraction: 0.76,
  );
  int _page = _start;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 196,
          child: PageView.builder(
            controller: _controller,
            // Bayangan kartu tidak terpotong di tepi area geser.
            clipBehavior: Clip.none,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final (image, title, text) = _slides[index % _slides.length];
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final current = _controller.position.haveDimensions
                      ? _controller.page ?? _start.toDouble()
                      : _start.toDouble();
                  final offset = (index - current).clamp(-1.0, 1.0);
                  final away = offset.abs();
                  return Opacity(
                    opacity: 1 - 0.25 * away,
                    child: Transform.rotate(
                      angle: offset * 0.087,
                      child: Transform.scale(
                        scale: 1 - 0.24 * away,
                        child: child,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
                  child: _Slide(image: image, title: title, text: text),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: groupbuyEaseOut,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: i == _page % _slides.length ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page % _slides.length
                      ? GroupbuyColors.ink
                      : const Color(0x33262626),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Slide extends StatelessWidget {
  final String image;
  final String title;
  final String text;

  const _Slide({required this.image, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      radius: 26,
      padding: EdgeInsets.zero,
      child: Container(
        decoration: const BoxDecoration(gradient: _softFill),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        // Mengecil kalau huruf HP diperbesar, supaya tidak keluar dari kartu.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 252,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(image, height: 64),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: GroupbuyColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _body,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Modules extends StatelessWidget {
  final bool isSupplier;
  final Widget groupbuy;

  const _Modules({required this.isSupplier, required this.groupbuy});

  @override
  Widget build(BuildContext context) {
    Widget card(String title, String text, String icon, Widget page) => SizedBox(
      width: 236,
      child: GlowCard(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
        onTap: () => _open(context, page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 92,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: _softFill,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Image.asset(
                'assets/groupbuy/$icon.png',
                width: 52,
                height: 52,
                color: const Color(0xFF55595A),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 9, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: GroupbuyColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: const TextStyle(
                      color: _body,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          card(
            'Katalog Produk',
            'Cari kemasan ramah lingkungan dari supplier terverifikasi.',
            'tab-katalog',
            const CatalogPage(),
          ),
          card(
            isSupplier ? 'Kampanye Produk Saya' : 'Patungan Beli',
            isSupplier
                ? 'Pantau patungan UMKM atas produk Anda.'
                : 'Gabung UMKM lain buat capai minimum order.',
            'tab-patungan',
            groupbuy,
          ),
          card(
            'Supplier',
            'Lihat profil dan status verifikasi supplier.',
            'tab-supplier',
            const SuppliersPage(),
          ),
          card(
            'Papan Kebutuhan',
            'Posting kemasan yang belum ada di katalog.',
            'tab-kebutuhan',
            const NeedsPage(),
          ),
        ],
      ),
    );
  }
}
