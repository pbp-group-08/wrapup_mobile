import 'package:flutter/material.dart';

import '../screens/catalog_page.dart';
import '../screens/groupbuy_page.dart';
import '../screens/home_page.dart';
import '../screens/login_page.dart';
import '../screens/needs_page.dart';
import '../screens/reviews_page.dart';
import '../screens/suppliers_page.dart';
import '../theme.dart';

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
    _DrawerItem('Masuk / Daftar', Icons.login, () => const LoginPage()),
  ];

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: WrapUpColors.navy),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'WrapUp',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Patungan kemasan ramah lingkungan',
                  style: TextStyle(color: WrapUpColors.lime),
                ),
              ],
            ),
          ),
          for (final item in _items)
            ListTile(
              leading: Icon(item.icon),
              title: Text(item.title),
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => item.builder()),
              ),
            ),
        ],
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
