import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'supplier_detail_page.dart';
import 'supplier_profile_page.dart';

/// halaman daftar pemasok dari endpoint /suppliers/api/.
class SuppliersPage extends StatefulWidget {
  const SuppliersPage({super.key});

  @override
  State<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends State<SuppliersPage> {
  final _searchController = TextEditingController();
  final _locationController = TextEditingController();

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
    _locationController.dispose();
    super.dispose();
  }

  String _buildSuppliersUrl() {
    final params = <String, String>{};
    final query = _searchController.text.trim();
    final location = _locationController.text.trim();
    if (query.isNotEmpty) {
      params['q'] = query;
    }
    if (location.isNotEmpty) {
      params['location'] = location;
    }
    if (_verifiedOnly) {
      params['verified_only'] = 'true';
    }
    final base = apiUrl('/suppliers/api/');
    if (params.isEmpty) return base;
    return Uri.parse(base).replace(queryParameters: params).toString();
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

  void _applyFilters() {
    setState(() {
      _suppliersFuture = _fetchSuppliers();
    });
  }

  void _resetFilters() {
    _searchController.clear();
    _locationController.clear();
    setState(() {
      _verifiedOnly = false;
      _suppliersFuture = _fetchSuppliers();
    });
  }

  Future<void> _refresh() async {
    final next = _fetchSuppliers();
    setState(() => _suppliersFuture = next);
    await next.catchError((_) => <Supplier>[]);
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _locationController.text.trim().isNotEmpty ||
      _verifiedOnly;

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
    final isSupplier =
        request.loggedIn &&
        request.jsonData['role']?.toString().toUpperCase() == 'SUPPLIER';

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pemasok')),
      drawer: const AppDrawer(),
      floatingActionButton: isSupplier
          ? FloatingActionButton.extended(
              backgroundColor: WrapUpColors.green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Kelola Profil'),
              onPressed: _openMyProfile,
            )
          : null,
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari nama usaha...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _applyFilters();
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _applyFilters(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _locationController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Filter provinsi atau kota...',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: _locationController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _locationController.clear();
                              _applyFilters();
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _applyFilters(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilterChip(
                      label: const Text('Terverifikasi saja'),
                      selected: _verifiedOnly,
                      selectedColor: WrapUpColors.lime,
                      checkmarkColor: WrapUpColors.navy,
                      onSelected: (selected) {
                        _verifiedOnly = selected;
                        _applyFilters();
                      },
                    ),
                    const Spacer(),
                    if (_hasActiveFilters)
                      TextButton(
                        onPressed: _resetFilters,
                        child: const Text('Reset'),
                      ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: WrapUpColors.navy,
                      ),
                      onPressed: _applyFilters,
                      child: const Text('Cari'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<Supplier>>(
              future: _suppliersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _StatusMessage(
                    icon: Icons.cloud_off,
                    text: 'Gagal memuat daftar pemasok.\n${snapshot.error}',
                    onRetry: _refresh,
                  );
                }
                final suppliers = snapshot.data ?? const [];
                if (suppliers.isEmpty) {
                  return _StatusMessage(
                    icon: Icons.storefront_outlined,
                    text: _hasActiveFilters
                        ? 'Tidak ada pemasok yang cocok dengan filter.'
                        : 'Belum ada pemasok terdaftar.',
                    onRetry: _refresh,
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: suppliers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, index) {
                      final supplier = suppliers[index];
                      return SupplierCard(
                        supplier: supplier,
                        onTap: () => _openDetail(supplier),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// kartu ringkas pemasok untuk daftar.
class SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback? onTap;

  const SupplierCard({
    super.key,
    required this.supplier,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeBg = supplier.isVerified
        ? WrapUpColors.lime
        : Colors.grey.shade200;
    final badgeFg = supplier.isVerified
        ? WrapUpColors.navy
        : Colors.grey.shade700;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: WrapUpColors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: WrapUpColors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supplier.businessName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: WrapUpColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                supplier.locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          supplier.isVerified
                              ? Icons.verified_outlined
                              : Icons.schedule_outlined,
                          size: 13,
                          color: badgeFg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          supplier.verificationLabel,
                          style: TextStyle(
                            color: badgeFg,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (supplier.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  supplier.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade800,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '@${supplier.username}',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Lihat detail',
                    style: TextStyle(
                      color: WrapUpColors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: WrapUpColors.green,
                  ),
                ],
              ),
            ],
          ),
        ),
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
            Icon(icon, size: 48, color: WrapUpColors.navy),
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
