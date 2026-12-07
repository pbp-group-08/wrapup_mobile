import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/review.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'login_page.dart';

/// Halaman Review & Rating yang terintegrasi penuh dengan endpoint DRF:
/// - `GET  /reviews/api/?supplier_id=&mine=1&q=`    daftar ulasan
/// - `GET  /suppliers/api/`                         daftar pemasok (filter & form)
/// - `POST /reviews/api/supplier/<id>/create/`      tambah ulasan
/// - `POST /reviews/api/<id>/update/`               ubah ulasan sendiri
/// - `POST /reviews/api/<id>/delete/`               hapus ulasan sendiri
class ReviewsPage extends StatefulWidget {
  final int? initialSupplierId;

  const ReviewsPage({super.key, this.initialSupplierId});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  late Future<List<Review>> _reviewsFuture;
  final TextEditingController _searchController = TextEditingController();
  List<SupplierOption> _suppliers = [];

  int? _selectedSupplierId; // null = semua pemasok
  int? _selectedRatingFilter; // null = semua rating
  bool _onlyMine = false;

  @override
  void initState() {
    super.initState();
    _selectedSupplierId = widget.initialSupplierId;
    _reviewsFuture = _fetchReviews();
    _fetchSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Helper respons API
  // ---------------------------------------------------------------------------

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

  /// Ambil pesan dari {"error": "..."} atau {"errors": {...}} (standar wrapup/api.py).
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
  // Pengambilan data dari endpoint DRF
  // ---------------------------------------------------------------------------

  Future<List<Review>> _fetchReviews() async {
    final request = context.read<CookieRequest>();
    final q = _searchController.text.trim();
    final params = <String>[
      if (_selectedSupplierId != null) 'supplier_id=$_selectedSupplierId',
      if (_onlyMine) 'mine=1',
      if (q.isNotEmpty) 'q=${Uri.encodeComponent(q)}',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final response = await request.get(apiUrl('/reviews/api/$query'));
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final results =
        (response['results'] as List? ?? []).cast<Map<String, dynamic>>();
    return results.map(Review.fromJson).toList();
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
        if (mounted) setState(() => _suppliers = list);
      }
    } catch (_) {
      // Daftar pemasok hanya untuk dropdown filter & form; halaman tetap jalan tanpanya.
    }
  }

  Future<void> _refresh() async {
    final next = _fetchReviews();
    if (mounted) {
      setState(() {
        _reviewsFuture = next;
      });
    }
    await next.catchError((_) => <Review>[]);
  }

  // ---------------------------------------------------------------------------
  // Aksi tambah / ubah / hapus ulasan
  // ---------------------------------------------------------------------------

  Future<bool> _ensureLoggedIn() async {
    final request = context.read<CookieRequest>();
    if (request.loggedIn) return true;

    final shouldLogin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Perlu Masuk'),
        content: const Text(
          'Anda harus masuk terlebih dahulu untuk menulis atau mengelola ulasan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: WrapUpColors.green),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
    if (shouldLogin == true && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (mounted) {
        setState(() {});
        _refresh();
      }
    }
    return false;
  }

  Future<void> _openReviewForm({Review? existing}) async {
    if (!await _ensureLoggedIn()) return;
    if (!mounted) return;

    if (existing == null && _suppliers.isEmpty) {
      await _fetchSuppliers();
      if (_suppliers.isEmpty) {
        _showSnackBar(
          'Daftar pemasok belum tersedia. Pastikan sudah ada profil supplier aktif.',
          isError: true,
        );
        return;
      }
    }
    if (!mounted) return;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReviewFormSheet(
        suppliers: _suppliers,
        existing: existing,
        initialSupplierId: _selectedSupplierId,
      ),
    );
    if (saved == true) {
      _showSnackBar(
        existing == null
            ? 'Ulasan berhasil ditambahkan!'
            : 'Ulasan berhasil diperbarui!',
        isError: false,
      );
      _refresh();
    }
  }

  Future<void> _deleteReview(Review review) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Ulasan'),
        content: Text('Hapus ulasan Anda untuk ${review.supplierName}?'),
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
    if (confirm != true || !mounted) return;

    try {
      final request = context.read<CookieRequest>();
      final response = await request.postJson(
        apiUrl('/reviews/api/${review.id}/delete/'),
        jsonEncode({}),
      );
      if (response is Map && response['deleted'] != null) {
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
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final userData =
        request.loggedIn ? request.jsonData : const <String, dynamic>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Review & Rating')),
      drawer: const AppDrawer(),
      body: FutureBuilder<List<Review>>(
        future: _reviewsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Message(
              icon: Icons.cloud_off,
              text: 'Gagal memuat ulasan.\n${snapshot.error}',
              onRetry: _refresh,
            );
          }

          final all = snapshot.data ?? [];
          final filtered = _selectedRatingFilter == null
              ? all
              : all.where((r) => r.rating == _selectedRatingFilter).toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
              children: [
                _RatingSummary(reviews: all),
                const SizedBox(height: 16),
                _buildSearchField(),
                const SizedBox(height: 12),
                _buildSupplierFilter(),
                const SizedBox(height: 12),
                _buildChips(request.loggedIn),
                const SizedBox(height: 16),
                Text(
                  'Ulasan Pengguna (${filtered.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: WrapUpColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                if (filtered.isEmpty)
                  _EmptyCard(onlyMine: _onlyMine)
                else
                  ...filtered.map(
                    (review) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ReviewCard(
                        review: review,
                        isMine: request.loggedIn && review.isOwnedBy(userData),
                        onEdit: () => _openReviewForm(existing: review),
                        onDelete: () => _deleteReview(review),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: WrapUpColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Tulis Ulasan'),
        onPressed: () => _openReviewForm(),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Cari isi ulasan...',
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                  _refresh();
                },
              )
            : null,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _refresh(),
    );
  }

  Widget _buildSupplierFilter() {
    return Row(
      children: [
        const Icon(Icons.filter_list, size: 20, color: WrapUpColors.navy),
        const SizedBox(width: 8),
        const Text(
          'Pemasok:',
          style:
              TextStyle(fontWeight: FontWeight.bold, color: WrapUpColors.navy),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                isExpanded: true,
                value: _suppliers.any((s) => s.id == _selectedSupplierId)
                    ? _selectedSupplierId
                    : null,
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Semua Pemasok'),
                  ),
                  ..._suppliers.map(
                    (s) => DropdownMenuItem<int?>(
                      value: s.id,
                      child:
                          Text(s.businessName, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() => _selectedSupplierId = val);
                  _refresh();
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChips(bool isLoggedIn) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: const Text('Semua Rating'),
              selected: _selectedRatingFilter == null,
              onSelected: (_) => setState(() => _selectedRatingFilter = null),
              selectedColor: WrapUpColors.lime,
              checkmarkColor: WrapUpColors.navy,
            ),
          ),
          for (final star in [5, 4, 3, 2, 1])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$star'),
                    const SizedBox(width: 2),
                    const Icon(Icons.star_rounded,
                        size: 16, color: Colors.amber),
                  ],
                ),
                selected: _selectedRatingFilter == star,
                onSelected: (selected) =>
                    setState(() => _selectedRatingFilter = selected ? star : null),
                selectedColor: WrapUpColors.lime,
                checkmarkColor: WrapUpColors.navy,
              ),
            ),
          if (isLoggedIn)
            FilterChip(
              avatar: const Icon(Icons.person, size: 16),
              label: const Text('Ulasan Saya'),
              selected: _onlyMine,
              selectedColor: WrapUpColors.lime,
              checkmarkColor: WrapUpColors.navy,
              onSelected: (val) {
                setState(() => _onlyMine = val);
                _refresh();
              },
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Form tambah / ubah ulasan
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
        Navigator.pop(context, true);
      } else {
        final message = _ReviewsPageState.extractErrorMessage(response);
        setState(() => _errorMessage = message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Gagal mengirim ulasan: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isEdit ? 'Ubah Ulasan' : 'Tulis Ulasan Pemasok',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: WrapUpColors.navy,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Pemasok',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              if (widget.isEdit)
                InputDecorator(
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  child: Text(widget.existing!.supplierName),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _supplierId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  items: widget.suppliers
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.businessName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _supplierId = val),
                  validator: (val) => val == null ? 'Pilih pemasok' : null,
                ),
              const SizedBox(height: 16),
              const Text(
                'Rating Kepuasan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber.shade700,
                      size: 36,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  );
                }),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ulasan Anda',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _commentController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText:
                      'Bagikan pengalaman Anda mengenai kualitas produk, pengiriman, atau pelayanan pemasok.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ulasan tidak boleh kosong'
                    : null,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WrapUpColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.isEdit ? 'Simpan Perubahan' : 'Kirim Ulasan',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Widget pendukung
// -----------------------------------------------------------------------------

class _RatingSummary extends StatelessWidget {
  final List<Review> reviews;

  const _RatingSummary({required this.reviews});

  @override
  Widget build(BuildContext context) {
    final total = reviews.length;
    final average = total == 0
        ? 0.0
        : reviews.fold<int>(0, (s, r) => s + r.rating) / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0 ? '-' : average.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: WrapUpColors.navy,
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < average.round()
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber.shade700,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$total ulasan',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                children: [5, 4, 3, 2, 1].map((star) {
                  final count = reviews.where((r) => r.rating == star).length;
                  final pct = total == 0 ? 0.0 : count / total;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.5),
                    child: Row(
                      children: [
                        Text(
                          '$star',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 6,
                              backgroundColor: WrapUpColors.cream,
                              color: WrapUpColors.green,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 16,
                          child: Text(
                            '$count',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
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
      ),
    );
  }
}

class ReviewCard extends StatelessWidget {
  final Review review;
  final bool isMine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ReviewCard({
    super.key,
    required this.review,
    required this.isMine,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: WrapUpColors.leaf.withValues(alpha: 0.2),
                  child: Text(
                    review.reviewerName.isNotEmpty
                        ? review.reviewerName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: WrapUpColors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMine
                            ? '${review.reviewerName} (Anda)'
                            : review.reviewerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        review.formattedDate,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < review.rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber.shade700,
                      size: 18,
                    ),
                  ),
                ),
                if (isMine)
                  PopupMenuButton<String>(
                    tooltip: 'Kelola ulasan',
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (value) =>
                        value == 'edit' ? onEdit() : onDelete(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Ubah'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          leading: Icon(Icons.delete_outline, color: Colors.red),
                          title: Text(
                            'Hapus',
                            style: TextStyle(color: Colors.red),
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: WrapUpColors.cream,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: WrapUpColors.lime.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 14,
                    color: WrapUpColors.navy,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Pemasok: ${review.supplierName}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: WrapUpColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              review.comment,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final bool onlyMine;

  const _EmptyCard({required this.onlyMine});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.rate_review_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              onlyMine
                  ? 'Anda belum menulis ulasan.'
                  : 'Belum ada ulasan untuk filter ini.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              'Coba ganti filter atau tulis ulasan pertama.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
        ),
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
