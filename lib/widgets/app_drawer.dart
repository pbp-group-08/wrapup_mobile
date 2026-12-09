import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../screens/catalog_page.dart';
import '../screens/groupbuy_page.dart';
import '../screens/groupbuy_style.dart';
import '../screens/home_page.dart';
import '../screens/login_page.dart';
import '../screens/needs_page.dart';
import '../screens/reviews_page.dart';
import '../screens/suppliers_page.dart';
import 'wrapup_chrome.dart';

/// Navigasi utama aplikasi. Halaman modul baru ditambahkan ke daftar [_items].
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static final List<_DrawerItem> _items = [
    _DrawerItem('Beranda', Icons.home_outlined, () => const HomePage()),
    _DrawerItem(
      'Patungan Beli',
      Icons.groups_outlined,
      () => const GroupbuyPage(),
    ),
    _DrawerItem(
      'Katalog Produk',
      Icons.inventory_2_outlined,
      () => const CatalogPage(),
    ),
    _DrawerItem(
      'Review & Rating',
      Icons.star_outline,
      () => const ReviewsPage(),
    ),
    _DrawerItem(
      'Papan Kebutuhan',
      Icons.campaign_outlined,
      () => const NeedsPage(),
    ),
    _DrawerItem(
      'Pemasok',
      Icons.storefront_outlined,
      () => const SuppliersPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final hideGroupbuy = isSupplierSession(request);
    final items = hideGroupbuy
        ? _items.where((item) => item.title != 'Patungan Beli').toList()
        : _items;
    final account = request.loggedIn
        ? _DrawerItem(
            'Akun Saya',
            Icons.person_outline,
            () => const LoginPage(),
          )
        : _DrawerItem('Masuk / Daftar', Icons.login, () => const LoginPage());

    return Theme(
      data: groupbuyTheme(context),
      // Menu putih, jadi jam dan baterai harus gelap walau header halamannya gelap.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Drawer(
          backgroundColor: Colors.white,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                // Mengecil kalau huruf HP diperbesar, supaya muat di header.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/branding/logo-mark.png', height: 44),
                      const SizedBox(height: 10),
                      const Text(
                        'WRAP UP!',
                        style: TextStyle(
                          fontFamily: groupbuyFont,
                          color: GroupbuyColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Eco Packaging Hub',
                        style: TextStyle(
                          fontFamily: groupbuyFont,
                          color: GroupbuyColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final item in [...items, account])
                ListTile(
                  leading: Icon(item.icon, color: GroupbuyColors.ink),
                  title: Text(
                    item.title,
                    style: const TextStyle(
                      fontFamily: groupbuyFont,
                      color: GroupbuyColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => item.builder()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerItem {
  final String title;
  final IconData icon;
  final Widget Function() builder;

  const _DrawerItem(this.title, this.icon, this.builder);
}
