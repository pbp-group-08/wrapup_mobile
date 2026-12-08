import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../widgets/app_drawer.dart';
import 'reviews_page.dart';
import 'supplier_detail_page.dart';
import 'supplier_profile_page.dart';
import 'suppliers_style.dart';

/// halaman daftar pemasok dari endpoint `/suppliers/api/`.
class SuppliersPage extends StatefulWidget {
  const SuppliersPage({super.key});

  @override
  State<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends State<SuppliersPage> {
  final _searchController = TextEditingController();

  bool _verifiedOnly = false;
  late Future<List<Supplier>> _suppliersFuture;

  @override
  void initState() {
    super.initState();
    _suppliersFuture = _fetchSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _buildSuppliersUrl() {
    final base = apiUrl('/suppliers/api/');
    if (!_verifiedOnly) return base;
    return Uri.parse(
      base,
    ).replace(queryParameters: {'verified_only': 'true'}).toString();
  }

  Future<List<Supplier>> _fetchSuppliers() async {
    final request = context.read<CookieRequest>();
    final response = await request.get(_buildSuppliersUrl());
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final rawResults = (response as Map)['results'] as List? ?? const [];
    return rawResults
        .map((item) => Supplier.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  List<Supplier> _filterLocally(List<Supplier> all) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return all;
    return all.where((s) {
      return s.businessName.toLowerCase().contains(query) ||
          s.city.toLowerCase().contains(query) ||
          s.province.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _refresh() async {
    final next = _fetchSuppliers();
    setState(() {
      _suppliersFuture = next;
    });
    await next.catchError((_) => <Supplier>[]);
  }

  void _resetFilters() {
    _searchController.clear();
    _verifiedOnly = false;
    _refresh();
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty || _verifiedOnly;

  Future<void> _openDetail(Supplier supplier) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierDetailPage(
          supplierId: supplier.id,
          initialSupplier: supplier,
        ),
      ),
    );
    // muat ulang daftar jika profil diubah atau dihapus dari halaman detail
    if (changed == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _openReviews(Supplier supplier) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewsPage(initialSupplierId: supplier.id),
      ),
    );
  }

  Future<void> _openMyProfile() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SupplierProfilePage()),
    );
    // muat ulang daftar jika profil pemasok baru dibuat atau diperbarui
    if (changed == true && mounted) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final isSupplier =
        request.loggedIn &&
        request.jsonData['role']?.toString().toUpperCase() == 'SUPPLIER';

    return Theme(
      data: suppliersTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: suppliersAppBar(
            context,
            username: activeUsername,
            onAfterLogin: () {
              if (mounted) _refresh();
            },
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const SupplierNavBar(atList: true),
          floatingActionButton: isSupplier
              ? FloatingActionButton.extended(
                  backgroundColor: SupplierColors.ink,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  shape: const StadiumBorder(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Kelola Profil Saya',
                    style: TextStyle(
                      fontFamily: suppliersFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: _openMyProfile,
                )
              : null,
          body: FutureBuilder<List<Supplier>>(
            future: _suppliersFuture,
            builder: (context, snapshot) {
              final loading =
                  snapshot.connectionState != ConnectionState.done;
              final allSuppliers = snapshot.data ?? const <Supplier>[];
              final suppliers = _filterLocally(allSuppliers);

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: EdgeInsets.only(
                    top: 6,
                    bottom: isSupplier ? 92 : 24,
                  ),
                  children: [
                    const _SuppliersHero(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        decoration: supplierFieldDecoration(
                          hint: 'Cari nama atau lokasi supplier',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 14, right: 9),
                            child: Image.asset(
                              'assets/groupbuy/search.png',
                              width: 18,
                              height: 18,
                              color: SupplierColors.ink,
                            ),
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ).copyWith(
                          prefixIconConstraints: const BoxConstraints(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            SupplierChip(
                              label: 'Semua',
                              selected: !_verifiedOnly,
                              onTap: () {
                                if (!_verifiedOnly) return;
                                _verifiedOnly = false;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            SupplierChip(
                              label: 'Terverifikasi',
                              selected: _verifiedOnly,
                              onTap: () {
                                if (_verifiedOnly) return;
                                _verifiedOnly = true;
                                _refresh();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Daftar Supplier',
                              style: TextStyle(
                                fontFamily: suppliersFont,
                                color: SupplierColors.blueHeading,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!loading && !snapshot.hasError)
                            Text(
                              '${suppliers.length} supplier',
                              style: const TextStyle(
                                fontFamily: suppliersFont,
                                color: SupplierColors.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snapshot.hasError)
                      _StatusMessage(
                        icon: Icons.cloud_off,
                        text: 'Gagal memuat daftar pemasok.\n${snapshot.error}',
                        onRetry: _refresh,
                      )
                    else if (suppliers.isEmpty)
                      _EmptySuppliers(
                        hasActiveFilters: _hasActiveFilters,
                        onReset: _resetFilters,
                        onRetry: _refresh,
                      )
                    else
                      for (final supplier in suppliers)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: SupplierCard(
                            supplier: supplier,
                            onTap: () => _openDetail(supplier),
                            onReviewsTap: () => _openReviews(supplier),
                          ),
                        ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: SupplierFooter(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SuppliersHero extends StatelessWidget {
  const _SuppliersHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: SupplierColors.ink),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Supplier',
                    style: TextStyle(
                      fontFamily: suppliersFont,
                      color: SupplierColors.ink,
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Temukan supplier kemasan ramah lingkungan',
                  style: TextStyle(
                    fontFamily: suppliersFont,
                    color: SupplierColors.ink,
                    fontSize: 20,
                    height: 1.2,
                    letterSpacing: -0.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/groupbuy/tab-supplier.png',
              width: 36,
              height: 36,
              color: SupplierColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// kartu ringkas pemasok sesuai desain figma.
class SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback? onTap;
  final VoidCallback? onReviewsTap;

  const SupplierCard({
    super.key,
    required this.supplier,
    this.onTap,
    this.onReviewsTap,
  });

  @override
  Widget build(BuildContext context) {
    return SupplierGlowCard(
      onTap: onTap,
      radius: 28,
      border: 3,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  supplier.businessName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    color: SupplierColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SupplierVerifiedBadge(
                isVerified: supplier.isVerified,
                label: supplier.isVerified
                    ? 'Terverifikasi'
                    : 'Belum Verifikasi',
              ),
            ],
          ),
          const SizedBox(height: 8),
          // tampilkan lokasi pada baris penuh agar provinsi panjang tidak terpotong
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.location_on,
                  size: 13,
                  color: Color(0xFFE53935),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  supplier.locationLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    color: SupplierColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (supplier.description.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              supplier.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: suppliersFont,
                color: SupplierColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onTap,
                  child: const Text('Detail Profil'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onReviewsTap ?? onTap,
                icon: const Icon(Icons.auto_awesome, size: 14),
                label: const Text('Ulasan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptySuppliers extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onReset;
  final Future<void> Function() onRetry;

  const _EmptySuppliers({
    required this.hasActiveFilters,
    required this.onReset,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 12),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
              ),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 40,
              color: SupplierColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasActiveFilters
                ? 'Tidak ada supplier yang cocok'
                : 'Belum ada supplier terdaftar',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: suppliersFont,
              color: SupplierColors.ink,
              fontSize: 17,
              letterSpacing: -0.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilters
                ? 'Ubah kata kunci atau reset filter untuk melihat semua supplier.'
                : 'Tarik layar ke bawah untuk memuat ulang data supplier.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: suppliersFont,
              color: SupplierColors.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: hasActiveFilters ? onReset : onRetry,
            child: Text(hasActiveFilters ? 'Reset filter' : 'Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final Future<void> Function() onRetry;

  const _StatusMessage({
    required this.icon,
    required this.text,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: SupplierColors.ink),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
