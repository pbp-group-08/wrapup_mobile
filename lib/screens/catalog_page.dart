import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../models/supplier.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_sheets.dart';
import 'catalog_style.dart';
import 'product_detail_page.dart';
import 'product_form_page.dart';
import 'supplier_profile_page.dart';

/// Halaman daftar katalog produk kemasan dari `/catalog/api/products/`.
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
  bool _isOpeningForm = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedMaterial = 'Semua';

  /// null: semua jenis material. Disaring server, sama dengan filter di web.
  bool? _foodGrade;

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
      final resultsFuture = request.get(
        apiUrl(
          '/catalog/api/products/${_foodGrade == null ? '' : '?food_grade=$_foodGrade'}',
        ),
      );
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
          _selectedMaterial == 'Semua' ||
          product.materialName == _selectedMaterial;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch =
          q.isEmpty ||
          product.name.toLowerCase().contains(q) ||
          product.supplierName.toLowerCase().contains(q) ||
          product.materialName.toLowerCase().contains(q);
      return matchesMaterial && matchesSearch;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedMaterial != 'Semua' ||
      _foodGrade != null;

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedMaterial = 'Semua';
    });
    if (_foodGrade != null) _setFoodGrade(null);
  }

  void _setFoodGrade(bool? value) {
    _foodGrade = value;
    _fetchProducts();
  }

  /// Produk hanya bisa ditambah kalau profil supplier sudah lengkap.
  Future<bool> _hasCompleteProfile() async {
    final request = context.read<CookieRequest>();
    try {
      final response = await request.get(apiUrl('/suppliers/api/profile/'));
      if (response is! Map || response['id'] == null) {
        // Selain "belum dibuat", biarkan server yang memeriksa saat produk disimpan.
        final error = (response is Map ? response['error'] : null)?.toString();
        return !(error ?? '').contains('belum dibuat');
      }
      return Supplier.fromJson(Map<String, dynamic>.from(response)).isComplete;
    } catch (_) {
      return true;
    }
  }

  Future<void> _openCreateForm() async {
    if (_isOpeningForm) return;
    _isOpeningForm = true;
    final complete = await _hasCompleteProfile();
    _isOpeningForm = false;
    if (!mounted) return;
    if (!complete) {
      showCatalogSnackBar(
        context,
        'Lengkapi profil supplier dulu sebelum menambah produk.',
        isError: true,
      );
      final saved = await Navigator.push<Object?>(
        context,
        MaterialPageRoute(builder: (_) => const SupplierProfilePage()),
      );
      if (saved != true || !mounted) return;
    }
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProductFormPage()),
    );
    if (created == true && mounted) {
      _fetchProducts();
    }
  }

  Future<void> _openDetail(Product product, int? currentSupplierId) async {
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
    if (changed == true && mounted) {
      _fetchProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final isSupplier = _checkIsSupplier(request);
    final currentSupplierId = _getCurrentSupplierId(request);
    final filtered = _filteredProducts;

    return Theme(
      data: catalogTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: catalogAppBar(
            context,
            username: activeUsername,
            onAfterLogin: () {
              if (mounted) _fetchProducts();
            },
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const CatalogNavBar(atList: true),
          floatingActionButton: isSupplier
              ? FloatingActionButton.extended(
                  backgroundColor: CatalogColors.ink,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  shape: const StadiumBorder(),
                  onPressed: _openCreateForm,
                  icon: Image.asset(
                    'assets/groupbuy/plus.png',
                    width: 16,
                    height: 16,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Tambah Produk',
                    style: TextStyle(
                      fontFamily: catalogFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: _fetchProducts,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: 6,
                bottom: isSupplier ? 92 : 24,
              ),
              children: [
                const _CatalogHero(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: catalogFieldDecoration(
                      hint: 'Cari produk, material, atau supplier',
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 14, right: 9),
                        child: Image.asset(
                          'assets/groupbuy/search.png',
                          width: 18,
                          height: 18,
                          color: CatalogColors.ink,
                        ),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ).copyWith(prefixIconConstraints: const BoxConstraints()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final mat in _availableMaterials)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CatalogChip(
                              label: mat,
                              selected: mat == _selectedMaterial,
                              onTap: () =>
                                  setState(() => _selectedMaterial = mat),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, value) in const [
                        ('Food grade', true),
                        ('Non food grade', false),
                      ])
                        CatalogChip(
                          label: label,
                          selected: _foodGrade == value,
                          onTap: () => _setFoodGrade(
                            _foodGrade == value ? null : value,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Katalog Kemasan',
                          style: TextStyle(
                            fontFamily: catalogFont,
                            color: CatalogColors.blueHeading,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!_isLoading && _errorMessage == null)
                        Text(
                          '${filtered.length} produk',
                          style: const TextStyle(
                            fontFamily: catalogFont,
                            color: CatalogColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isLoading)
                  const SkeletonCards(count: 3)
                else if (_errorMessage != null)
                  _StatusBlock(
                    icon: Icons.cloud_off,
                    text: _errorMessage!,
                    buttonLabel: 'Coba Lagi',
                    onPressed: _fetchProducts,
                  )
                else if (filtered.isEmpty)
                  _StatusBlock(
                    icon: Icons.inventory_2_outlined,
                    text: !_hasActiveFilters
                        ? 'Belum ada produk di katalog.'
                        : 'Tidak ada produk yang cocok dengan filter.',
                    buttonLabel: _hasActiveFilters ? 'Reset Filter' : 'Muat Ulang',
                    onPressed: _hasActiveFilters ? _resetFilters : _fetchProducts,
                  )
                else
                  for (final product in filtered)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: ProductCard(
                        product: product,
                        isOwner:
                            currentSupplierId != null &&
                            product.supplier == currentSupplierId,
                        isSupplier: isSupplier,
                        onTap: () => _openDetail(product, currentSupplierId),
                      ),
                    ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: CatalogFooter(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogHero extends StatelessWidget {
  const _CatalogHero();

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
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: CatalogColors.ink),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Katalog Produk',
                    style: TextStyle(
                      fontFamily: catalogFont,
                      color: CatalogColors.ink,
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kemasan hijau untuk bisnis masa depan',
                  style: TextStyle(
                    fontFamily: catalogFont,
                    color: CatalogColors.ink,
                    fontSize: 19,
                    height: 1.2,
                    letterSpacing: -0.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/groupbuy/tab-katalog.png',
              width: 32,
              height: 32,
              color: CatalogColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu produk responsif sesuai desain Figma (tanpa tinggi tetap agar teks aman di layar kecil).
class ProductCard extends StatelessWidget {
  final Product product;
  final bool isOwner;
  final bool isSupplier;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    this.isOwner = false,
    this.isSupplier = false,
    this.onTap,
  });

  static IconData iconForMaterial(String materialName) {
    final lower = materialName.toLowerCase();
    if (lower.contains('bambu') ||
        lower.contains('daun') ||
        lower.contains('janur')) {
      return Icons.eco_outlined;
    }
    if (lower.contains('kertas') || lower.contains('karton')) {
      return Icons.inventory_2_outlined;
    }
    if (lower.contains('anyaman') ||
        lower.contains('mendong') ||
        lower.contains('pandan')) {
      return Icons.shopping_bag_outlined;
    }
    if (lower.contains('piring') || lower.contains('bagasse')) {
      return Icons.restaurant_outlined;
    }
    return Icons.recycling;
  }

  @override
  Widget build(BuildContext context) {
    return CatalogGlowCard(
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: product.materialName.isNotEmpty
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: CatalogColors.lime,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            product.materialName,
                            style: const TextStyle(
                              fontFamily: catalogFont,
                              color: CatalogColors.ink,
                              fontSize: 11,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: CatalogColors.ink, width: 1),
                ),
                child: Text(
                  'MOQ ${product.minOrder}',
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    color: CatalogColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: catalogFont,
              color: CatalogColors.ink,
              fontSize: 17,
              height: 1.22,
              letterSpacing: -0.35,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  product.supplierName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    color: CatalogColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isOwner) ...[
                const SizedBox(width: 8),
                const _PillBadge(
                  label: 'Produk Anda',
                  icon: Icons.verified_user,
                  background: CatalogColors.navActiveBg,
                  foreground: CatalogColors.ink,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${product.formattedPrice} / pcs',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: catalogFont,
              color: CatalogColors.blue,
              fontSize: 16,
              letterSpacing: -0.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              ),
              onPressed: onTap,
              child: Text(
                isSupplier ? 'Lihat Detail' : 'Detail & Program Patungan',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;

  const _PillBadge({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: catalogFont,
                color: foreground,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBlock extends StatelessWidget {
  final IconData icon;
  final String text;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _StatusBlock({
    required this.icon,
    required this.text,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
              ),
            ),
            child: Icon(icon, size: 36, color: CatalogColors.ink),
          ),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: catalogFont,
              color: CatalogColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
        ],
      ),
    );
  }
}
