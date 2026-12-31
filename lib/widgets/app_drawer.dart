import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../screens/groupbuy_style.dart';
import '../screens/login_page.dart';
import 'wrapup_chrome.dart';

/// Navigasi utama aplikasi. Halaman modul baru ditambahkan ke [moduleEntries].
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final items = moduleEntries(request);
    final account = request.loggedIn
        ? MenuEntry('Akun Saya', Icons.person_outline, () => const LoginPage())
        : MenuEntry('Masuk / Daftar', Icons.login, () => const LoginPage());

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
                  onTap: () => openModule(context, item.builder()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
