import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_chrome.dart';
import '../widgets/wrapup_sheets.dart';
import 'catalog_style.dart';
import 'groupbuy_form_page.dart';
import 'groupbuy_page.dart';
import 'product_form_page.dart';

/// Halaman detail satu produk kemasan dari `/catalog/api/products/<id>/`.
class ProductDetailPage extends StatefulWidget {
  final int productId;
  final Product? initialProduct;
  final int? currentSupplierId;

  const ProductDetailPage({
    super.key,
    required this.productId,
    this.initialProduct,
    this.currentSupplierId,
  });

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product? _product;
  int? _currentSupplierId;
  bool _isLoading = true;
  bool _isDeleting = false;
  bool _hasChanges = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    _currentSupplierId = widget.currentSupplierId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchProductDetail();
    });
  }

  int? _resolveSupplierId(CookieRequest request) {
    if (_currentSupplierId != null) return _currentSupplierId;
    final rawSupplierId = request.jsonData['supplier_id'] ??
        (request.jsonData['supplier'] is Map
            ? request.jsonData['supplier']['id']
            : request.jsonData['supplier']);
    if (rawSupplierId is int) return rawSupplierId;
    return int.tryParse(rawSupplierId?.toString() ?? '');
  }

  bool _canManageProduct(CookieRequest request, Product? product) {
    if (!request.loggedIn || product == null) return false;
    final role = request.jsonData['role']?.toString().toUpperCase();
    if (role != 'SUPPLIER') return false;

    final currentSupplierId = _resolveSupplierId(request);
    return currentSupplierId != null && product.supplier == currentSupplierId;
  }

  Future<void> _fetchCurrentSupplierId(CookieRequest request) async {
    if (!request.loggedIn) return;
    final role = request.jsonData['role']?.toString().toUpperCase();
    if (role != 'SUPPLIER' || _resolveSupplierId(request) != null) return;

    try {
      final response = await request.get(apiUrl('/suppliers/api/profile/'));
      if (!mounted) return;
      if (response is Map && response['id'] != null) {
        final id = response['id'] is int
            ? response['id'] as int
            : int.tryParse(response['id'].toString());
        if (id != null) {
          setState(() => _currentSupplierId = id);
        }
      }
    } catch (_) {
      // Profil supplier belum dibuat atau tidak terjangkau.
    }
  }

  Future<void> _fetchProductDetail() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final detailFuture = request.get(
        apiUrl('/catalog/api/products/${widget.productId}/'),
      );
      await _fetchCurrentSupplierId(request);
      final response = await detailFuture;
      if (!mounted) return;

      if (response is Map && response['id'] != null) {
        setState(() {
          _product = Product.fromJson(Map<String, dynamic>.from(response));
          _isLoading = false;
        });
      } else {
        final message = (response is Map && response['error'] != null)
            ? response['error'].toString()
            : 'Produk tidak ditemukan.';
        setState(() {
          _errorMessage = message;
          _isLoading = false;
        });
        if (_product != null) {
          showCatalogSnackBar(context, message, isError: true);
        }
      }
    } catch (e) {
      if (!mounted) return;
      final message = 'Gagal memuat detail produk: $e';
      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
      if (_product != null) {
        showCatalogSnackBar(context, message, isError: true);
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final product = _product;
    if (product == null || _isDeleting) return;

    final confirmed = await showConfirmSheet(
      context,
      title: 'Hapus Produk?',
      message: '"${product.name}" dan semua kampanye patungannya akan dihapus dan tidak bisa dikembalikan.',
      confirmLabel: 'Hapus Produk',
      cancelLabel: 'Batal',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    final request = context.read<CookieRequest>();

    try {
      final response = await request.postJson(
        apiUrl('/catalog/api/products/${product.id}/delete/'),
        jsonEncode({}),
      );
      if (!mounted) return;

      if (response is Map && response['error'] != null) {
        showCatalogSnackBar(context, response['error'].toString(), isError: true);
      } else if (response is Map && response['deleted'] != null) {
        showCatalogSnackBar(context, 'Produk berhasil dihapus.', isError: false);
        Navigator.pop(context, true);
      } else {
        showCatalogSnackBar(context, 'Gagal menghapus produk.', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      showCatalogSnackBar(context, 'Gagal menghapus produk: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _openEditForm() async {
    final product = _product;
    if (product == null) return;

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormPage(product: product),
      ),
    );

    if (updated == true && mounted) {
      _hasChanges = true;
      await _fetchProductDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final product = _product;
    final canManage = _canManageProduct(request, product);
    final isSupplier = isSupplierSession(request);

    return Theme(
      data: catalogTheme(context),
      child: Builder(
        builder: (context) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.pop(context, _hasChanges);
            }
          },
          child: Scaffold(
            appBar: catalogAppBar(
              context,
              username: activeUsername,
              onAfterLogin: () {
                _hasChanges = true;
                if (mounted) _fetchProductDetail();
              },
            ),
            drawer: const AppDrawer(),
            bottomNavigationBar: const CatalogNavBar(),
            body: _buildBody(
              product,
              canManage: canManage,
              isSupplier: isSupplier,
              isAdmin: isAdminSession(request),
              isLoggedIn: request.loggedIn,
            ),
          ),
        ),
      ),
    );
  }

  Widget _deleteButton(String label) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: CatalogColors.red,
      side: const BorderSide(color: CatalogColors.red, width: 1.2),
    ),
    onPressed: _isDeleting ? null : _confirmAndDelete,
    child: Text(_isDeleting ? 'Menghapus...' : label),
  );

  Future<void> _openCampaigns(Product product) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => GroupbuyPage(
        initialQuery: product.name,
        initialProductId: product.id,
      ),
    ),
  );

  Future<void> _createCampaign(Product product) async {
    final created = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupbuyFormPage(initialProductId: product.id),
      ),
    );
    if (created == null || !mounted) return;
    showCatalogSnackBar(context, 'Kampanye berhasil dibuat.', isError: false);
    _openCampaigns(product);
  }

  Widget _buildBody(
    Product? product, {
    required bool canManage,
    required bool isSupplier,
    required bool isAdmin,
    required bool isLoggedIn,
  }) {
    if (_isLoading && product == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 24),
        child: SkeletonCards(count: 2),
      );
    }

    if (_errorMessage != null && product == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: CatalogColors.red),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _fetchProductDetail,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (product == null) return const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: _fetchProductDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          CatalogBackRow(
            label: 'Katalog',
            onTap: () => Navigator.pop(context, _hasChanges),
          ),
          CatalogGlowCard(
            radius: 26,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (product.materialName.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: CatalogColors.lime,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          product.materialName,
                          style: const TextStyle(
                            fontFamily: catalogFont,
                            color: CatalogColors.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    if (canManage)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: CatalogColors.navActiveBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Produk Anda',
                          style: TextStyle(
                            fontFamily: catalogFont,
                            color: CatalogColors.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  product.name,
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 22,
                    height: 1.2,
                    letterSpacing: -0.4,
                    fontWeight: FontWeight.w800,
                    color: CatalogColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.supplierName,
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 13,
                    color: CatalogColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Harga Satuan',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 11,
                    color: CatalogColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  product.formattedPrice,
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 22,
                    height: 1.15,
                    letterSpacing: -0.5,
                    fontWeight: FontWeight.w800,
                    color: CatalogColors.blue,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Minimum Order (MOQ)',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 11,
                    color: CatalogColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.minOrder} pcs',
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: CatalogColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CatalogGlowCard(
            radius: 26,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: CatalogColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  product.description.isNotEmpty
                      ? product.description
                      : 'Tidak ada deskripsi tambahan.',
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    fontSize: 13,
                    height: 1.55,
                    color: CatalogColors.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (canManage) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _openEditForm,
                    child: const Text('Ubah Produk'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _deleteButton('Hapus'),
                ),
              ],
            ),
          ] else if (!isSupplier) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _openCampaigns(product),
                child: const Text('Lihat Program Patungan'),
              ),
            ),
            if (isLoggedIn && !isAdmin) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _createCampaign(product),
                  child: const Text('Buat Kampanye Baru'),
                ),
              ),
            ],
            if (isAdmin) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _deleteButton('Hapus Produk (Admin)'),
              ),
            ],
          ],
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: CatalogFooter(),
          ),
        ],
      ),
    );
  }
}
