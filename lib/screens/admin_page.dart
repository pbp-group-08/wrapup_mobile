import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../widgets/wrapup_chrome.dart';
import 'catalog_page.dart';
import 'groupbuy_page.dart';
import 'groupbuy_style.dart';
import 'needs_page.dart';
import 'reviews_page.dart';
import 'supplier_verification_page.dart';

/// Menu khusus admin. Tiap baris membuka halaman modulnya; tombol admin (misalnya Hapus)
/// ada di halaman itu. Izinnya tetap diperiksa server.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  static final List<(String, String, IconData, Widget Function())> _items = [
    (
      'Verifikasi Supplier',
      'Beri atau cabut tanda terverifikasi',
      Icons.verified_outlined,
      () => const SupplierVerificationPage(),
    ),
    (
      'Kelola Ulasan',
      'Lihat dan hapus ulasan',
      Icons.star_outline,
      () => const ReviewsPage(),
    ),
    (
      'Kelola Kebutuhan',
      'Lihat dan hapus kebutuhan',
      Icons.campaign_outlined,
      () => const NeedsPage(),
    ),
    (
      'Kelola Produk',
      'Lihat dan hapus produk',
      Icons.inventory_2_outlined,
      () => const CatalogPage(),
    ),
    (
      'Kelola Kampanye',
      'Lihat dan hapus kampanye patungan',
      Icons.groups_outlined,
      () => const GroupbuyPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final isAdmin = isAdminSession(request);
    return Theme(
      data: groupbuyTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: groupbuyAppBar(
            context,
            username: request.loggedIn
                ? request.jsonData['username']?.toString()
                : null,
            showName: true,
          ),
          bottomNavigationBar: const WrapUpNavBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const Text(
                'Menu Admin',
                style: TextStyle(
                  color: GroupbuyColors.ink,
                  fontSize: 24,
                  letterSpacing: -0.7,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAdmin
                    ? 'Kelola isi WrapUp langsung dari aplikasi.'
                    : 'Halaman ini khusus akun admin.',
                style: const TextStyle(
                  color: GroupbuyColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              if (isAdmin)
                for (final (title, text, icon, page) in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlowCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => page()),
                      ),
                      child: _AdminRow(title: title, text: text, icon: icon),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminRow extends StatelessWidget {
  final String title;
  final String text;
  final IconData icon;

  const _AdminRow({
    required this.title,
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
            ),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 21, color: GroupbuyColors.ink),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: GroupbuyColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                text,
                style: const TextStyle(
                  color: GroupbuyColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: GroupbuyColors.muted,
        ),
      ],
    );
  }
}
