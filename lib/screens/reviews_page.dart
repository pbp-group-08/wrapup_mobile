import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/review.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_sheets.dart';
import 'login_page.dart';
import 'reviews_style.dart';

/// Data ulasan dan daftar ringkasan tak terfilter untuk kartu skor rata-rata.
class _ReviewsData {
  final List<Review> reviews;
  final List<Review> summaryReviews;

  const _ReviewsData({required this.reviews, required this.summaryReviews});
}

/// Halaman Ulasan & Rating sesuai desain Figma mobile, terhubung penuh ke DRF:
/// - `GET  /reviews/api/?supplier_id=&mine=1&q=`    daftar ulasan
/// - `GET  /suppliers/api/`                         daftar supplier
/// - `POST /reviews/api/supplier/<id>/create/`      tambah ulasan
/// - `POST /reviews/api/<id>/update/`               ubah ulasan sendiri
/// - `POST /reviews/api/<id>/delete/`               hapus ulasan (pemilik / admin)
class ReviewsPage extends StatefulWidget {
  final int? initialSupplierId;

  const ReviewsPage({super.key, this.initialSupplierId});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  late Future<_ReviewsData> _reviewsFuture;
  final TextEditingController _searchController = TextEditingController();
  List<SupplierOption> _suppliers = [];
  Set<int> _myReviewedSupplierIds = {};

  int? _selectedSupplierId; // null = Semua Supplier
  int? _selectedRatingFilter; // null = Semua bintang
  bool _onlyMine = false;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _selectedSupplierId = widget.initialSupplierId;
    _reviewsFuture = _fetchReviews();
    _fetchSuppliers();
    if (widget.initialSupplierId != null) {
      _syncAllMyReviewedSuppliers();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Helper respons & pesan
  // ---------------------------------------------------------------------------

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: reviewsFont,
            color: isError ? Colors.white : ReviewColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: isError ? ReviewColors.danger : ReviewColors.lime,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static String extractErrorMessage(dynamic response) {
    if (response is Map) {
      if (response['error'] != null) return response['error'].toString();
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = <String>[];
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) return messages.join('\n');
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  // ---------------------------------------------------------------------------
  // Pengambilan data DRF
  // ---------------------------------------------------------------------------

  Future<_ReviewsData> _fetchReviews() async {
    final request = context.read<CookieRequest>();
    final isUmkm = request.loggedIn &&
        request.jsonData['role']?.toString().toUpperCase() == 'UMKM';
    final q = _searchController.text.trim();
    final filterMine = _onlyMine && isUmkm;
    final params = <String>[
      if (_selectedSupplierId != null) 'supplier_id=$_selectedSupplierId',
      if (filterMine) 'mine=1',
      if (q.isNotEmpty) 'q=${Uri.encodeComponent(q)}',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final response = await request.get(apiUrl('/reviews/api/$query'));
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final results =
        (response['results'] as List? ?? []).cast<Map<String, dynamic>>();
    final list = results.map(Review.fromJson).toList();

    // Ambil seluruh ulasan supplier (tanpa mine/q) agar rata-rata rating tidak berubah saat difilter.
    List<Review> summaryList = list;
    if (filterMine || q.isNotEmpty) {
      final summaryQuery =
          _selectedSupplierId != null ? '?supplier_id=$_selectedSupplierId' : '';
      try {
        final summaryRes =
            await request.get(apiUrl('/reviews/api/$summaryQuery'));
        if (summaryRes is Map && summaryRes['results'] is List) {
          summaryList = (summaryRes['results'] as List)
              .cast<Map<String, dynamic>>()
              .map(Review.fromJson)
              .toList();
        }
      } catch (_) {
        // Jika gagal ambil ringkasan, fallback ke list aktif.
      }
    }

    // Sinkronkan daftar supplier yang sudah diulas hanya saat tidak sedang mencari (tanpa q).
    if (!request.loggedIn) {
      _myReviewedSupplierIds = {};
    } else if (q.isEmpty) {
      final userData = request.jsonData;
      final ownedIds = list
          .where((r) => r.isOwnedBy(userData))
          .map((r) => r.supplierId)
          .toSet();
      if (_selectedSupplierId == null && !filterMine) {
        _myReviewedSupplierIds = ownedIds;
      } else if (_selectedSupplierId != null) {
        final next = {..._myReviewedSupplierIds};
        if (ownedIds.contains(_selectedSupplierId)) {
          next.add(_selectedSupplierId!);
        } else {
          next.remove(_selectedSupplierId);
        }
        _myReviewedSupplierIds = next;
      } else {
        _myReviewedSupplierIds = {..._myReviewedSupplierIds, ...ownedIds};
      }
    }

    return _ReviewsData(reviews: list, summaryReviews: summaryList);
  }

  /// Ambil seluruh supplier yang pernah diulas akun ini (tanpa filter pencarian q).
  Future<void> _syncAllMyReviewedSuppliers() async {
    try {
      final request = context.read<CookieRequest>();
      if (!request.loggedIn) return;
      final userData = request.jsonData;
      final response = await request.get(apiUrl('/reviews/api/?mine=1'));
      if (response is Map && response['results'] is List) {
        final ids = (response['results'] as List)
            .cast<Map<String, dynamic>>()
            .map(Review.fromJson)
            .where((r) => r.isOwnedBy(userData))
            .map((r) => r.supplierId)
            .toSet();
        if (mounted) {
          setState(() {
            _myReviewedSupplierIds = ids;
          });
        }
      }
    } catch (_) {
      // Abaikan jika gagal; tetap memakai data dari fetch utama.
    }
  }

  Future<void> _fetchSuppliers() async {
    try {
      final request = context.read<CookieRequest>();
      final response = await request.get(apiUrl('/suppliers/api/'));
      if (response is Map && response['results'] is List) {
        final list = (response['results'] as List)
            .cast<Map<String, dynamic>>()
            .map(SupplierOption.fromJson)
            .toList();
        if (mounted) {
          setState(() {
            _suppliers = list;
          });
        }
      }
    } catch (_) {
      // Daftar pemasok opsional untuk filter; halaman tetap berjalan tanpanya.
    }
  }

  Future<void> _refresh() async {
    final next = _fetchReviews();
    if (mounted) {
      setState(() {
        _reviewsFuture = next;
      });
    }
    await next.catchError(
      (_) => const _ReviewsData(reviews: [], summaryReviews: []),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedRatingFilter = null;
      _onlyMine = false;
      _showSearch = false;
      if (widget.initialSupplierId == null) {
        _selectedSupplierId = null;
      }
    });
    _refresh();
  }

  Future<void> _goToLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (mounted) {
      final request = context.read<CookieRequest>();
      final isUmkm = request.loggedIn &&
          request.jsonData['role']?.toString().toUpperCase() == 'UMKM';
      setState(() {
        if (!isUmkm) _onlyMine = false;
      });
      _syncAllMyReviewedSuppliers();
      _refresh();
    }
  }

  // ---------------------------------------------------------------------------
  // Pilih pemasok, tulis, ubah, dan hapus ulasan
  // ---------------------------------------------------------------------------

  String get _selectedSupplierLabel {
    if (_selectedSupplierId == null) return 'Semua Supplier';
    for (final s in _suppliers) {
      if (s.id == _selectedSupplierId) return s.businessName;
    }
    return 'Supplier #$_selectedSupplierId';
  }

  static const _allSuppliersOption = SupplierOption(
    id: -1,
    businessName: 'Semua Supplier',
  );

  Future<void> _openSupplierPicker() async {
    if (_suppliers.isEmpty) await _fetchSuppliers();
    if (!mounted) return;

    final options = <SupplierOption>[_allSuppliersOption, ..._suppliers];
    final current = _selectedSupplierId == null
        ? _allSuppliersOption
        : options
              .where((s) => s.id == _selectedSupplierId)
              .firstOrNull;

    final picked = await showPickerSheet<SupplierOption>(
      context,
      title: 'Pilih supplier',
      options: options,
      selected: current,
      labelOf: (s) => s.businessName,
    );

    if (picked == null || !mounted) return;
    final nextId = picked.id == -1 ? null : picked.id;
    if (nextId != _selectedSupplierId) {
      setState(() {
        _selectedSupplierId = nextId;
      });
      _refresh();
    }
  }

  Future<void> _openReviewForm({
    Review? existing,
    Set<int> reviewedSupplierIds = const {},
  }) async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      await _goToLogin();
      return;
    }
    final isUmkm =
        request.jsonData['role']?.toString().toUpperCase() == 'UMKM';
    if (existing == null && !isUmkm) {
      _showSnackBar(
        'Hanya akun UMKM yang dapat menulis ulasan supplier.',
        isError: true,
      );
      return;
    }

    if (existing == null && _suppliers.isEmpty) {
      await _fetchSuppliers();
      if (_suppliers.isEmpty) {
        _showSnackBar(
          'Daftar supplier belum tersedia. Pastikan sudah ada profil supplier aktif.',
          isError: true,
        );
        return;
      }
    }
    if (!mounted) return;

    final availableSuppliers = existing != null
        ? _suppliers
        : _suppliers
            .where((s) => !reviewedSupplierIds.contains(s.id))
            .toList();

    if (existing == null && availableSuppliers.isEmpty) {
      _showSnackBar(
        'Anda sudah memberi ulasan untuk semua supplier yang tersedia.',
        isError: true,
      );
      return;
    }

    final savedSupplierId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Theme(
        data: reviewsTheme(context),
        child: _ReviewFormSheet(
          suppliers:
              availableSuppliers.isEmpty ? _suppliers : availableSuppliers,
          existing: existing,
          initialSupplierId: _selectedSupplierId,
        ),
      ),
    );
    if (savedSupplierId != null) {
      if (existing == null && mounted) {
        setState(() {
          _myReviewedSupplierIds = {..._myReviewedSupplierIds, savedSupplierId};
        });
      }
      _showSnackBar(
        existing == null
            ? 'Ulasan berhasil ditambahkan!'
            : 'Ulasan berhasil diperbarui!',
        isError: false,
      );
      _refresh();
    }
  }

  Future<void> _deleteReview(Review review, {required bool isOwn}) async {
    final confirm = await showConfirmSheet(
      context,
      title: 'Hapus ulasan ini?',
      message: isOwn
          ? 'Ulasan Anda untuk ${review.supplierName} akan dihapus permanen.'
          : 'Ulasan dari ${review.reviewerName} akan dihapus.',
      confirmLabel: 'Hapus Ulasan',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirm || !mounted) return;

    try {
      final request = context.read<CookieRequest>();
      final response = await request.postJson(
        apiUrl('/reviews/api/${review.id}/delete/'),
        jsonEncode({}),
      );
      if (response is Map && response['deleted'] != null) {
        if (mounted) {
          setState(() {
            _myReviewedSupplierIds = {..._myReviewedSupplierIds}
              ..remove(review.supplierId);
          });
        }
        _showSnackBar('Ulasan berhasil dihapus.', isError: false);
        _refresh();
      } else {
        _showSnackBar(extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menghapus ulasan: $e', isError: true);
    }
  }

  // ---------------------------------------------------------------------------
  // UI sesuai Figma
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isLoggedIn = request.loggedIn;
    final userData = isLoggedIn ? request.jsonData : const <String, dynamic>{};
    final username = isLoggedIn ? userData['username']?.toString() : null;
    final isUmkm =
        isLoggedIn && userData['role']?.toString().toUpperCase() == 'UMKM';
    final isAdmin = isLoggedIn &&
        (userData['is_admin'] == true ||
            userData['role']?.toString().toUpperCase() == 'ADMIN');

    return Theme(
      data: reviewsTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: reviewsAppBar(
            context,
            username: username,
            onAfterLogin: () {
              if (mounted) {
                setState(() {});
                _refresh();
              }
            },
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const ReviewsNavBar(),
          body: FutureBuilder<_ReviewsData>(
            future: _reviewsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SingleChildScrollView(
                  padding: EdgeInsets.only(top: 16),
                  child: SkeletonCards(count: 2),
                );
              }
              if (snapshot.hasError) {
                return _Message(
                  icon: Icons.cloud_off_outlined,
                  text: 'Gagal memuat ulasan.\n${snapshot.error}',
                  onRetry: _refresh,
                );
              }

              final data = snapshot.data ??
                  const _ReviewsData(reviews: [], summaryReviews: []);
              final all = data.reviews;
              final filtered = _selectedRatingFilter == null
                  ? all
                  : all
                      .where((r) => r.rating == _selectedRatingFilter)
                      .toList();
              final hasActiveFilter = _selectedRatingFilter != null ||
                  _onlyMine ||
                  _searchController.text.trim().isNotEmpty ||
                  (widget.initialSupplierId == null &&
                      _selectedSupplierId != null);

              final reviewedIds = isLoggedIn
                  ? {
                      ..._myReviewedSupplierIds,
                      ...all
                          .where((r) => r.isOwnedBy(userData))
                          .map((r) => r.supplierId),
                    }
                  : const <int>{};
              final alreadyReviewedSelected = _selectedSupplierId != null &&
                  reviewedIds.contains(_selectedSupplierId);
              final allSuppliersReviewed = _suppliers.isNotEmpty &&
                  _suppliers.every((s) => reviewedIds.contains(s.id));
              final hasReviewed =
                  alreadyReviewedSelected || allSuppliersReviewed;

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    _buildSupplierHeader(context),
                    const SizedBox(height: 4),
                    const Text(
                      'Ulasan & Rating',
                      style: TextStyle(
                        fontFamily: reviewsFont,
                        fontSize: 22,
                        height: 1.25,
                        letterSpacing: -0.65,
                        fontWeight: FontWeight.w800,
                        color: ReviewColors.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _RatingSummaryCard(reviews: data.summaryReviews),
                    const SizedBox(height: 14),
                    _buildActionSection(
                      isLoggedIn: isLoggedIn,
                      isUmkm: isUmkm,
                      hasReviewed: hasReviewed,
                      reviewedIds: reviewedIds,
                    ),
                    const SizedBox(height: 14),
                    _buildFilterChips(isUmkm),
                    if (_showSearch) ...[
                      const SizedBox(height: 12),
                      _buildSearchField(),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Ulasan Pelanggan (${filtered.length})',
                      style: const TextStyle(
                        fontFamily: reviewsFont,
                        fontSize: 14,
                        letterSpacing: -0.3,
                        fontWeight: FontWeight.w800,
                        color: ReviewColors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty)
                      _EmptyCard(
                        onlyMine: _onlyMine,
                        hasActiveFilter: hasActiveFilter,
                        onReset: _resetFilters,
                      )
                    else
                      ...filtered.map(
                        (review) {
                          final isOwn = isLoggedIn && review.isOwnedBy(userData);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: ReviewCard(
                              review: review,
                              isMine: isOwn,
                              canDelete: isOwn || isAdmin,
                              showSupplierName: _selectedSupplierId == null,
                              onEdit: () => _openReviewForm(existing: review),
                              onDelete: () =>
                                  _deleteReview(review, isOwn: isOwn),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        '© WrapUp · Eco Packaging Hub',
                        style: TextStyle(
                          fontFamily: reviewsFont,
                          color: Color(0xFF333333),
                          fontSize: 11.5,
                          letterSpacing: -0.3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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

  /// Baris "‹ Eco Pack Jaya" seperti di Figma, sekaligus pemilih pemasok & tombol cari.
  Widget _buildSupplierHeader(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              if (canPop) {
                Navigator.maybePop(context);
              } else if (_selectedSupplierId != null) {
                setState(() {
                  _selectedSupplierId = null;
                });
                _refresh();
              } else {
                _openSupplierPicker();
              }
            },
            child: const Padding(
              padding: EdgeInsets.only(right: 4, top: 4, bottom: 4),
              child: Icon(
                Icons.chevron_left,
                size: 18,
                color: ReviewColors.ink,
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                key: const ValueKey('supplier_picker_button'),
                borderRadius: BorderRadius.circular(8),
                onTap: _openSupplierPicker,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _selectedSupplierLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: reviewsFont,
                            color: ReviewColors.ink,
                            fontSize: 12.5,
                            letterSpacing: -0.3,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: ReviewColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('toggle_search_button'),
            tooltip: 'Cari ulasan',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
              size: 19,
              color: ReviewColors.ink,
            ),
            onPressed: () {
              final hadQuery = _searchController.text.trim().isNotEmpty;
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) _searchController.clear();
              });
              if (!_showSearch && hadQuery) _refresh();
            },
          ),
        ],
      ),
    );
  }

  /// Banner status & tombol utama sesuai 2 frame Figma (sebelum login & setelah login).
  Widget _buildActionSection({
    required bool isLoggedIn,
    required bool isUmkm,
    required bool hasReviewed,
    required Set<int> reviewedIds,
  }) {
    if (!isLoggedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: ReviewColors.infoBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Hanya UMKM yang sudah login yang dapat menulis ulasan.',
              style: TextStyle(
                fontFamily: reviewsFont,
                color: ReviewColors.infoText,
                fontSize: 11.5,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _goToLogin,
            child: const Text('Login Sekarang'),
          ),
        ],
      );
    }

    if (!isUmkm) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: ReviewColors.infoBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'Hanya akun UMKM yang dapat menulis ulasan supplier.',
          style: TextStyle(
            fontFamily: reviewsFont,
            color: ReviewColors.infoText,
            fontSize: 11.5,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (hasReviewed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: ReviewColors.lime,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'Anda sudah memberi ulasan untuk supplier ini. Edit atau hapus di bawah.',
          style: TextStyle(
            fontFamily: reviewsFont,
            color: ReviewColors.ink,
            fontSize: 11.5,
            height: 1.35,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return FilledButton(
      onPressed: () => _openReviewForm(reviewedSupplierIds: reviewedIds),
      child: const Text('Tulis Ulasan'),
    );
  }

  Widget _buildFilterChips(bool isUmkm) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ReviewsChip(
              label: 'Semua',
              selected: _selectedRatingFilter == null && !(_onlyMine && isUmkm),
              onTap: () {
                final hadMine = _onlyMine;
                setState(() {
                  _selectedRatingFilter = null;
                  _onlyMine = false;
                });
                if (hadMine) _refresh();
              },
            ),
          ),
          for (final star in [5, 4, 3, 2, 1])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ReviewsChip(
                label: '$star bintang',
                selected: _selectedRatingFilter == star,
                onTap: () {
                  setState(() {
                    _selectedRatingFilter =
                        _selectedRatingFilter == star ? null : star;
                  });
                },
              ),
            ),
          if (isUmkm)
            ReviewsChip(
              label: 'Ulasan Saya',
              selected: _onlyMine,
              onTap: () {
                setState(() {
                  _onlyMine = !_onlyMine;
                });
                _refresh();
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      style: const TextStyle(
        fontFamily: reviewsFont,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: ReviewColors.ink,
      ),
      decoration: InputDecoration(
        hintText: 'Cari ulasan...',
        hintStyle: const TextStyle(
          fontFamily: reviewsFont,
          fontSize: 12.5,
          color: ReviewColors.muted,
        ),
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 18,
          color: ReviewColors.muted,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close, size: 17),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                  _refresh();
                },
              )
            : null,
      ),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _refresh(),
    );
  }
}

// -----------------------------------------------------------------------------
// Kartu Ringkasan Rating (GlowCard + Bar Gradien sesuai Figma)
// -----------------------------------------------------------------------------

class _RatingSummaryCard extends StatelessWidget {
  final List<Review> reviews;

  const _RatingSummaryCard({required this.reviews});

  @override
  Widget build(BuildContext context) {
    final total = reviews.length;
    final average = total == 0
        ? 0.0
        : reviews.fold<int>(0, (s, r) => s + r.rating) / total;

    return ReviewsGlowCard(
      radius: 26,
      border: 2.3,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 105),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  average.toStringAsFixed(1),
                  style: const TextStyle(
                    fontFamily: reviewsFont,
                    fontSize: 36,
                    height: 1.05,
                    letterSpacing: -1.2,
                    fontWeight: FontWeight.w800,
                    color: ReviewColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$total ulasan UMKM',
                  style: const TextStyle(
                    fontFamily: reviewsFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: ReviewColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final count = reviews.where((r) => r.rating == star).length;
                final pct = total == 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        child: Text(
                          '$star',
                          style: const TextStyle(
                            fontFamily: reviewsFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: ReviewColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 6,
                            color: ReviewColors.track,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: pct,
                              heightFactor: 1,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      ReviewColors.blue,
                                      Color(0xFF9BE3F8),
                                      ReviewColors.lime,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Kartu Ulasan Pelanggan + Tombol "Edit Ulasan" & "Hapus" di Bawah Kartu
// -----------------------------------------------------------------------------

class ReviewCard extends StatelessWidget {
  final Review review;
  final bool isMine;
  final bool canDelete;
  final bool showSupplierName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ReviewCard({
    super.key,
    required this.review,
    required this.isMine,
    bool? canDelete,
    this.showSupplierName = true,
    required this.onEdit,
    required this.onDelete,
  }) : canDelete = canDelete ?? isMine;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReviewsGlowCard(
          radius: 22,
          border: 2,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          review.reviewerName,
                          style: const TextStyle(
                            fontFamily: reviewsFont,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            letterSpacing: -0.3,
                            color: ReviewColors.ink,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ReviewColors.lime,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'UMKM',
                            style: TextStyle(
                              fontFamily: reviewsFont,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: ReviewColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (index) => Icon(
                        Icons.star_rounded,
                        color: index < review.rating
                            ? ReviewColors.star
                            : ReviewColors.starEmpty,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                showSupplierName
                    ? '${review.formattedDate} · ${review.supplierName}'
                    : review.formattedDate,
                style: const TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ReviewColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                review.comment,
                style: const TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 13,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: ReviewColors.ink,
                ),
              ),
            ],
          ),
        ),
        if (isMine || canDelete) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (isMine)
                Expanded(
                  child: OutlinedButton(
                    onPressed: onEdit,
                    child: const Text('Edit Ulasan'),
                  ),
                ),
              if (isMine && canDelete) const SizedBox(width: 10),
              if (canDelete)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ReviewColors.danger,
                      side: const BorderSide(
                        color: ReviewColors.danger,
                        width: 1.2,
                      ),
                    ),
                    onPressed: onDelete,
                    child: const Text('Hapus'),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Bottom Sheet Form Tambah / Ubah Ulasan (Gaya Figma)
// -----------------------------------------------------------------------------

class _ReviewFormSheet extends StatefulWidget {
  final List<SupplierOption> suppliers;
  final Review? existing;
  final int? initialSupplierId;

  const _ReviewFormSheet({
    required this.suppliers,
    this.existing,
    this.initialSupplierId,
  });

  bool get isEdit => existing != null;

  @override
  State<_ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends State<_ReviewFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _commentController;
  late int _rating;
  int? _supplierId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _commentController = TextEditingController(text: r?.comment ?? '');
    _rating = r?.rating ?? 5;
    if (r != null) {
      _supplierId = r.supplierId;
    } else if (widget.suppliers.any((s) => s.id == widget.initialSupplierId)) {
      _supplierId = widget.initialSupplierId;
    } else if (widget.suppliers.isNotEmpty) {
      _supplierId = widget.suppliers.first.id;
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final request = context.read<CookieRequest>();
    final comment = _commentController.text.trim();
    try {
      final response = widget.isEdit
          ? await request.postJson(
              apiUrl('/reviews/api/${widget.existing!.id}/update/'),
              jsonEncode({'rating': _rating, 'comment': comment}),
            )
          : await request.postJson(
              apiUrl('/reviews/api/supplier/$_supplierId/create/'),
              jsonEncode({
                'supplier_id': _supplierId,
                'rating': _rating,
                'comment': comment,
              }),
            );

      if (!mounted) return;
      if (response is Map && response['id'] != null) {
        Navigator.pop(context, _supplierId ?? widget.existing?.supplierId ?? 0);
      } else {
        final message = _ReviewsPageState.extractErrorMessage(response);
        setState(() {
          _errorMessage = message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengirim ulasan: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder roundedBorder(Color color, [double width = 1.4]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: color, width: width),
        );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isEdit ? 'Edit Ulasan' : 'Tulis Ulasan Supplier',
                    style: const TextStyle(
                      fontFamily: reviewsFont,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ReviewColors.ink,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Supplier',
                style: TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ReviewColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              if (widget.isEdit)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: ReviewColors.line, width: 1.4),
                  ),
                  child: Text(
                    widget.existing!.supplierName,
                    style: const TextStyle(
                      fontFamily: reviewsFont,
                      fontWeight: FontWeight.w700,
                      color: ReviewColors.muted,
                    ),
                  ),
                )
              else
                FormField<SupplierOption>(
                  validator: (_) => _supplierId == null ? 'Pilih supplier' : null,
                  builder: (field) {
                    final current = widget.suppliers
                        .where((s) => s.id == _supplierId)
                        .firstOrNull;
                    return InkWell(
                      key: const ValueKey('review_supplier_field'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () async {
                        FocusScope.of(context).unfocus();
                        final picked = await showPickerSheet<SupplierOption>(
                          context,
                          title: 'Pilih supplier',
                          options: widget.suppliers,
                          selected: current,
                          labelOf: (s) => s.businessName,
                        );
                        if (picked == null || !mounted) return;
                        setState(() {
                          _supplierId = picked.id;
                        });
                        field.didChange(picked);
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          errorText: field.errorText,
                          border: roundedBorder(ReviewColors.ink),
                          enabledBorder: roundedBorder(ReviewColors.ink),
                          focusedBorder: roundedBorder(ReviewColors.blue, 1.8),
                          suffixIcon: const Icon(
                            Icons.unfold_more,
                            color: ReviewColors.ink,
                          ),
                        ),
                        child: Text(
                          current?.businessName ?? 'Pilih supplier...',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: reviewsFont,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: current == null
                                ? ReviewColors.muted
                                : ReviewColors.ink,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 16),
              const Text(
                'Rating Kepuasan',
                style: TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ReviewColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    icon: Icon(
                      Icons.star_rounded,
                      color: star <= _rating
                          ? ReviewColors.star
                          : ReviewColors.starEmpty,
                      size: 36,
                    ),
                    onPressed: () => setState(() {
                      _rating = star;
                    }),
                  );
                }),
              ),
              const SizedBox(height: 10),
              const Text(
                'Ulasan & Masukan',
                style: TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ReviewColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _commentController,
                maxLines: 4,
                style: const TextStyle(
                  fontFamily: reviewsFont,
                  fontSize: 13,
                  color: ReviewColors.ink,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Bagikan pengalaman Anda mengenai kualitas kemasan, kerapian, dan pengiriman...',
                  border: roundedBorder(ReviewColors.ink),
                  enabledBorder: roundedBorder(ReviewColors.ink),
                  focusedBorder: roundedBorder(ReviewColors.blue, 1.8),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ulasan tidak boleh kosong'
                    : null,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontFamily: reviewsFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ReviewColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const LoadingDots(color: Colors.white)
                    : Text(widget.isEdit ? 'Simpan Perubahan' : 'Kirim Ulasan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Empty & Error State
// -----------------------------------------------------------------------------

class _EmptyCard extends StatelessWidget {
  final bool onlyMine;
  final bool hasActiveFilter;
  final VoidCallback onReset;

  const _EmptyCard({
    required this.onlyMine,
    required this.hasActiveFilter,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final title = onlyMine
        ? 'Anda belum menulis ulasan.'
        : hasActiveFilter
            ? 'Tidak ada ulasan yang cocok dengan filter.'
            : 'Belum ada ulasan untuk supplier ini.';
    final subtitle = hasActiveFilter
        ? 'Coba ubah atau reset filter untuk melihat ulasan lainnya.'
        : 'Jadilah UMKM pertama yang memberikan ulasan!';

    return ReviewsGlowCard(
      radius: 22,
      border: 2,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          const Icon(
            Icons.rate_review_outlined,
            size: 40,
            color: ReviewColors.muted,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: reviewsFont,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: ReviewColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: reviewsFont,
              color: ReviewColors.muted,
              fontSize: 12,
            ),
          ),
          if (hasActiveFilter) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Reset Filter'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final Future<void> Function() onRetry;

  const _Message({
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
            Icon(icon, size: 44, color: ReviewColors.ink),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: reviewsFont,
                fontSize: 13,
                color: ReviewColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
