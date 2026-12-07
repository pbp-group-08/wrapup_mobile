import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../theme.dart';
import 'product_form_page.dart';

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
        setState(() {
          _errorMessage = (response is Map && response['error'] != null)
              ? response['error'].toString()
              : 'Produk tidak ditemukan.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail produk: $e';
        _isLoading = false;
      });
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : WrapUpColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmAndDelete() async {
    final product = _product;
    if (product == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Yakin ingin menghapus "${product.name}" dari katalog?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final request = context.read<CookieRequest>();

    try {
      final response = await request.postJson(
        apiUrl('/catalog/api/products/${product.id}/delete/'),
        jsonEncode({}),
      );
      if (!mounted) return;

      if (response is Map && response['error'] != null) {
        _showSnackBar(response['error'].toString(), isError: true);
      } else if (response is Map && response['deleted'] != null) {
        _showSnackBar('Produk berhasil dihapus.', isError: false);
        Navigator.pop(context, true);
      } else {
        _showSnackBar('Gagal menghapus produk.', isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menghapus produk: $e', isError: true);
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

    if (updated == true) {
      _hasChanges = true;
      await _fetchProductDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final product = _product;
    final canManage = _canManageProduct(request, product);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _hasChanges);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Produk'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          actions: [
            if (canManage) ...[
              IconButton(
                tooltip: 'Ubah Produk',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _openEditForm,
              ),
              IconButton(
                tooltip: 'Hapus Produk',
                icon: const Icon(Icons.delete_outline),
                onPressed: _isDeleting ? null : _confirmAndDelete,
              ),
            ],
          ],
        ),
        body: _buildBody(product, canManage),
      ),
    );
  }

  Widget _buildBody(Product? product, bool canManage) {
    if (_isLoading && product == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && product == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade600),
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
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: WrapUpColors.green.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.eco_outlined,
                          size: 52,
                          color: WrapUpColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: WrapUpColors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        product.materialName,
                        style: const TextStyle(
                          color: WrapUpColors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: WrapUpColors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.storefront, size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            product.supplierName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Harga Satuan',
                            value: '${product.formattedPrice} / pcs',
                            valueColor: WrapUpColors.green,
                          ),
                        ),
                        Expanded(
                          child: _InfoTile(
                            label: 'Minimum Order (MOQ)',
                            value: '${product.minOrder} pcs',
                            valueColor: WrapUpColors.navy,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    const Text(
                      'Deskripsi Produk',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: WrapUpColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.description.isNotEmpty
                          ? product.description
                          : 'Tidak ada deskripsi tambahan.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: WrapUpColors.navy),
                        foregroundColor: WrapUpColors.navy,
                      ),
                      onPressed: _openEditForm,
                      icon: const Icon(Icons.edit),
                      label: const Text('Ubah Produk'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.red.shade700,
                      ),
                      onPressed: _isDeleting ? null : _confirmAndDelete,
                      icon: const Icon(Icons.delete),
                      label: Text(_isDeleting ? 'Menghapus...' : 'Hapus Produk'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}