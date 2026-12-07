import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'product_detail_page.dart';
import 'product_form_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Product> _products = [];
  int? _currentSupplierId;
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedMaterial = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _checkIsSupplier(CookieRequest request) {
    if (!request.loggedIn) return false;
    final role = request.jsonData['role']?.toString().toUpperCase();
    return role == 'SUPPLIER';
  }

  int? _getCurrentSupplierId(CookieRequest request) {
    if (!request.loggedIn) return null;
    if (_currentSupplierId != null) return _currentSupplierId;
    final rawId = request.jsonData['supplier_id'] ??
        (request.jsonData['supplier'] is Map
            ? request.jsonData['supplier']['id']
            : request.jsonData['supplier']);
    if (rawId is int) return rawId;
    return int.tryParse(rawId?.toString() ?? '');
  }

  Future<void> _fetchCurrentSupplierId(CookieRequest request) async {
    if (!_checkIsSupplier(request)) {
      if (_currentSupplierId != null && mounted) {
        setState(() => _currentSupplierId = null);
      }
      return;
    }
    try {
      final response = await request.get(apiUrl('/suppliers/api/profile/'));
      if (!mounted) return;
      if (response is Map && response['id'] != null) {
        final id = response['id'] is int
            ? response['id'] as int
            : int.tryParse(response['id'].toString());
        if (id != null && id != _currentSupplierId) {
          setState(() => _currentSupplierId = id);
        }
      }
    } catch (_) {
      // Profil supplier mungkin belum dibuat; biarkan null.
    }
  }

  Future<void> _fetchProducts() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final resultsFuture = request.get(apiUrl('/catalog/api/products/'));
      await _fetchCurrentSupplierId(request);
      final response = await resultsFuture;
      if (!mounted) return;

      if (response is Map && response['results'] is List) {
        final list = <Product>[];
        for (final item in response['results'] as List) {
          if (item is Map) {
            list.add(Product.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        setState(() {
          _products = list;
          if (_selectedMaterial != 'Semua' &&
              !list.any((p) => p.materialName == _selectedMaterial)) {
            _selectedMaterial = 'Semua';
          }
          _isLoading = false;
        });
      } else if (response is List) {
        final list = <Product>[];
        for (final item in response) {
          if (item is Map) {
            list.add(Product.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        setState(() {
          _products = list;
          if (_selectedMaterial != 'Semua' &&
              !list.any((p) => p.materialName == _selectedMaterial)) {
            _selectedMaterial = 'Semua';
          }
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = (response is Map && response['error'] != null)
              ? response['error'].toString()
              : 'Format respons server tidak sesuai.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat katalog produk: $e';
        _isLoading = false;
      });
    }
  }

  List<String> get _availableMaterials {
    final set = <String>{'Semua'};
    for (final p in _products) {
      if (p.materialName.isNotEmpty) {
        set.add(p.materialName);
      }
    }
    return set.toList();
  }

  List<Product> get _filteredProducts {
    return _products.where((product) {
      final matchesMaterial =
          _selectedMaterial == 'Semua' || product.materialName == _selectedMaterial;
      final q = _searchQuery.toLowerCase();
      final matchesSearch = q.isEmpty ||
          product.name.toLowerCase().contains(q) ||
          product.supplierName.toLowerCase().contains(q) ||
          product.materialName.toLowerCase().contains(q);
      return matchesMaterial && matchesSearch;
    }).toList();
  }

  IconData _iconForMaterial(String materialName) {
    final lower = materialName.toLowerCase();
    if (lower.contains('bambu') || lower.contains('daun') || lower.contains('janur')) {
      return Icons.eco_outlined;
    }
    if (lower.contains('kertas') || lower.contains('karton')) {
      return Icons.inventory_2_outlined;
    }
    if (lower.contains('anyaman') || lower.contains('mendong') || lower.contains('pandan')) {
      return Icons.shopping_bag_outlined;
    }
    if (lower.contains('piring') || lower.contains('bagasse')) {
      return Icons.restaurant_outlined;
    }
    return Icons.recycling;
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProductFormPage()),
    );
    if (created == true) {
      _fetchProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isSupplier = _checkIsSupplier(request);
    final currentSupplierId = _getCurrentSupplierId(request);
    final filtered = _filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Produk'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _fetchProducts,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      floatingActionButton: isSupplier
          ? FloatingActionButton.extended(
              backgroundColor: WrapUpColors.green,
              foregroundColor: Colors.white,
              onPressed: _openCreateForm,
              icon: const Icon(Icons.add),
              label: const Text(
                'Tambah Produk',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Katalog Kemasan Ramah Lingkungan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: WrapUpColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Jelajahi kemasan ramah lingkungan langsung dari pemasok terpercaya.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Cari produk, material, atau supplier...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _availableMaterials.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final mat = _availableMaterials[index];
                    final isSelected = mat == _selectedMaterial;
                    return ChoiceChip(
                      label: Text(mat),
                      selected: isSelected,
                      selectedColor: WrapUpColors.green,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : WrapUpColors.navy,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _selectedMaterial = mat),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _buildBody(filtered, currentSupplierId),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(List<Product> filtered, int? currentSupplierId) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade600),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade700),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: WrapUpColors.green),
                onPressed: _fetchProducts,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 60),
          Icon(Icons.inventory_2_outlined, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _products.isEmpty
                  ? 'Belum ada produk di katalog.'
                  : 'Tidak ada produk yang cocok dengan pencarian.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: filtered.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final product = filtered[index];
        final isOwner =
            currentSupplierId != null && product.supplier == currentSupplierId;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailPage(
                    productId: product.id,
                    initialProduct: product,
                    currentSupplierId: currentSupplierId,
                  ),
                ),
              );
              if (changed == true) {
                _fetchProducts();
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: WrapUpColors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'MOQ ${product.minOrder}',
                          style: const TextStyle(
                            color: WrapUpColors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      if (isOwner)
                        const Icon(Icons.verified_user, size: 16, color: WrapUpColors.navy),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: Icon(
                        _iconForMaterial(product.materialName),
                        size: 48,
                        color: WrapUpColors.green,
                      ),
                    ),
                  ),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: WrapUpColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.materialName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.supplierName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${product.formattedPrice} / pcs',
                    style: const TextStyle(
                      color: WrapUpColors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}