import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../screens/admin_page.dart';
import '../screens/catalog_page.dart';
import '../screens/groupbuy_page.dart';
import '../screens/groupbuy_supplier_page.dart';
import '../screens/home_page.dart';
import '../screens/login_page.dart';
import '../screens/needs_page.dart';
import '../screens/reviews_page.dart';
import '../screens/suppliers_page.dart';

const _ink = Color(0xFF262626);
const _muted = Color(0xFF6B6E68);
const _border = Color(0xFFE3E5DF);
const _softSurface = Color(0xFFF5F7F2);
const _activePill = Color(0xFFE8F3B9);
const _font = 'PlusJakartaSans';

/// Cek apakah akun yang sedang login berperan sebagai SUPPLIER.
bool isSupplierSession(CookieRequest request) =>
    request.loggedIn &&
    request.jsonData['role']?.toString().toUpperCase() == 'SUPPLIER';

/// Akun admin: `is_admin` dari server, atau role ADMIN kalau server belum mengirimnya.
bool isAdminSession(CookieRequest request) =>
    request.loggedIn &&
    (request.jsonData['is_admin'] == true ||
        request.jsonData['role']?.toString().toUpperCase() == 'ADMIN');

/// Halaman patungan sesuai akun: supplier hanya melihat kampanye atas produknya sendiri.
Widget groupbuyHome(CookieRequest request) => isSupplierSession(request)
    ? const SupplierCampaignsPage()
    : const GroupbuyPage();

/// Pindah ke halaman utama modul dengan Beranda di bawahnya, supaya tombol Back
/// kembali ke Beranda dulu dan tidak langsung menutup aplikasi.
void openModule(BuildContext context, Widget page) {
  final navigator = Navigator.of(context);
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const HomePage()),
    (_) => false,
  );
  if (page is! HomePage) {
    navigator.push(MaterialPageRoute(builder: (_) => page));
  }
}

/// Isi menu utama sesuai akun; dipakai panel menu dan [AppDrawer].
List<MenuEntry> moduleEntries(CookieRequest request) => [
  MenuEntry('Beranda', Icons.home_outlined, () => const HomePage()),
  if (isAdminSession(request))
    MenuEntry(
      'Menu Admin',
      Icons.admin_panel_settings_outlined,
      () => const AdminPage(),
    ),
  MenuEntry(
    isSupplierSession(request) ? 'Kampanye Produk Saya' : 'Patungan MOQ',
    Icons.groups_outlined,
    () => groupbuyHome(request),
  ),
  MenuEntry(
    'Katalog Produk',
    Icons.inventory_2_outlined,
    () => const CatalogPage(),
  ),
  MenuEntry('Review & Rating', Icons.star_outline, () => const ReviewsPage()),
  MenuEntry(
    'Papan Kebutuhan',
    Icons.campaign_outlined,
    () => const NeedsPage(),
  ),
  MenuEntry('Supplier', Icons.storefront_outlined, () => const SuppliersPage()),
];

/// Tab aktif untuk [WrapUpNavBar].
enum WrapUpTab { home, catalog, groupbuy, suppliers, needs, reviews }

/// Membuka panel menu mengambang bergaya WrapUp dengan animasi halus (slide + scale + fade).
Future<void> showWrapUpMenu(BuildContext context) {
  final request = context.read<CookieRequest>();
  final loggedIn = request.loggedIn;
  final username = loggedIn
      ? (request.jsonData['username']?.toString() ?? '')
      : '';

  final items = moduleEntries(request);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup menu',
    barrierColor: const Color(0x52181A17),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, _, _) {
      final media = MediaQuery.of(dialogContext);
      final panelWidth = math.min(300.0, media.size.width - 36);

      void openPage(Widget Function() builder) {
        Navigator.of(dialogContext).pop();
        openModule(context, builder());
      }

      return SafeArea(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Material(
              key: const Key('wrapup-menu-panel'),
              color: Colors.white,
              elevation: 16,
              shadowColor: const Color(0x28000000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
                side: const BorderSide(color: _border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: panelWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 14, 14),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/branding/logo-mark.png',
                            height: 30,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'WRAP UP!',
                                  style: TextStyle(
                                    fontFamily: _font,
                                    color: _ink,
                                    fontSize: 17,
                                    height: 1.15,
                                    letterSpacing: -0.45,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Eco Packaging Hub',
                                  style: TextStyle(
                                    fontFamily: _font,
                                    color: _muted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: _softSurface,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.of(dialogContext).pop(),
                              child: const SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFECEFEC)),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 4),
                        itemBuilder: (_, index) {
                          final item = items[index];
                          return Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => openPage(item.builder),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: _softSurface,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        item.icon,
                                        size: 19,
                                        color: _ink,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: const TextStyle(
                                          fontFamily: _font,
                                          color: _ink,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: _muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFECEFEC)),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Material(
                        color: loggedIn ? _softSurface : _activePill,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => openPage(() => const LoginPage()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                if (loggedIn)
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: _ink,
                                    foregroundColor: Colors.white,
                                    child: Text(
                                      username.isEmpty
                                          ? '?'
                                          : username[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontFamily: _font,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.login_rounded,
                                    size: 20,
                                    color: _ink,
                                  ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    loggedIn ? 'Akun Saya' : 'Masuk / Daftar',
                                    style: const TextStyle(
                                      fontFamily: _font,
                                      color: _ink,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: _ink,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.16, 1, 0.3, 1),
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-0.1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            alignment: Alignment.centerLeft,
            child: child,
          ),
        ),
      );
    },
  );
}

/// Satu baris di menu utama.
class MenuEntry {
  final String title;
  final IconData icon;
  final Widget Function() builder;

  const MenuEntry(this.title, this.icon, this.builder);
}

/// Header bersama WrapUp: tombol menu halus di kiri atas, logo diperkecil di sebelahnya,
/// dan tombol Log In / avatar akun di kanan.
PreferredSizeWidget wrapUpAppBar(
  BuildContext context, {
  String? username,
  bool loaded = true,
  bool showName = false,
  VoidCallback? onAfterLogin,
}) {
  final wide = MediaQuery.sizeOf(context).width >= 360;

  return AppBar(
    automaticallyImplyLeading: false,
    titleSpacing: 14,
    toolbarHeight: 54,
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _BurgerButton(),
        const SizedBox(width: 10),
        Image.asset('assets/branding/logo-mark.png', height: 22),
        const SizedBox(width: 6),
        const Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'WRAP UP!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 13.5,
                  height: 1.12,
                  letterSpacing: -0.4,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              Text(
                'Eco Packaging Hub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 8,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    actions: [
      if (!loaded)
        const SizedBox.shrink()
      else if (username == null)
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 12),
            textStyle: const TextStyle(
              fontFamily: _font,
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
        Tooltip(
          message: 'Akun Saya',
          child: InkWell(
            key: const Key('wrapup-account-button'),
            borderRadius: BorderRadius.circular(999),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
              onAfterLogin?.call();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showName && wide)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 96),
                        child: Text(
                          username,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: _font,
                            color: Colors.black,
                            fontSize: 12,
                            letterSpacing: -0.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: _ink,
                    foregroundColor: Colors.white,
                    child: Text(
                      username.isEmpty ? '?' : username[0].toUpperCase(),
                      style: const TextStyle(
                        fontFamily: _font,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(width: 14),
    ],
  );
}

class _BurgerButton extends StatelessWidget {
  const _BurgerButton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
      width: width,
      height: 1.9,
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(999),
      ),
    );

    return Semantics(
      button: true,
      label: 'Menu',
      child: Tooltip(
        message: 'Menu',
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: const BorderSide(color: _border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('wrapup-menu-button'),
            onTap: () => showWrapUpMenu(context),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        bar(15),
                        const SizedBox(height: 3.5),
                        bar(11),
                        const SizedBox(height: 3.5),
                        bar(15),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation bar bersama untuk seluruh modul WrapUp.
///
/// Tab Patungan membuka kampanye produknya sendiri untuk akun `SUPPLIER`.
/// Cara pakai di halaman modul:
/// `bottomNavigationBar: const WrapUpNavBar(activeTab: WrapUpTab.catalog, atList: true)`
class WrapUpNavBar extends StatelessWidget {
  final WrapUpTab activeTab;

  /// true di halaman daftar modul aktif, supaya menekan tab yang sama tidak memuat ulang.
  final bool atList;

  const WrapUpNavBar({
    super.key,
    this.activeTab = WrapUpTab.home,
    this.atList = false,
  });

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();

    Widget item(
      WrapUpTab tab,
      String label,
      String icon,
      Widget Function() builder,
    ) {
      final active = activeTab == tab;
      final color = active ? _ink : _muted;
      return Expanded(
        child: InkWell(
          onTap: () {
            if (active && atList) return;
            openModule(context, builder());
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? _activePill : null,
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: _font,
                    color: color,
                    fontSize: 10,
                    height: 1.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  ),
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
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Row(
              children: [
                item(
                  WrapUpTab.catalog,
                  'Katalog',
                  'tab-katalog',
                  () => const CatalogPage(),
                ),
                item(
                  WrapUpTab.groupbuy,
                  isSupplierSession(request) ? 'Kampanye' : 'Patungan',
                  'tab-patungan',
                  () => groupbuyHome(request),
                ),
                item(
                  WrapUpTab.suppliers,
                  'Supplier',
                  'tab-supplier',
                  () => const SuppliersPage(),
                ),
                item(
                  WrapUpTab.needs,
                  'Kebutuhan',
                  'tab-kebutuhan',
                  () => const NeedsPage(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
