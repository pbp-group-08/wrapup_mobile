import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/review.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';

/// Halaman Review & Rating untuk melihat dan menulis ulasan pemasok kemasan.
class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  String _selectedSupplier = 'Semua Pemasok';
  int? _selectedRatingFilter;
  bool _isLoading = false;

  final List<String> _supplierList = [
    'Semua Pemasok',
    'CV Mendong Jaya',
    'PT Pandan Lestari',
    'EcoPack Nusantara',
    'GreenWrap Bio',
  ];

  late List<Review> _reviews;

  @override
  void initState() {
    super.initState();
    _reviews = _getInitialDummyReviews();
    _fetchReviewsFromApi();
  }

  /// Data ulasan awal (dummy) yang sesuai tema UMKM & kemasan ramah lingkungan.
  List<Review> _getInitialDummyReviews() {
    return [
      Review(
        id: 1,
        supplierId: 1,
        supplierName: 'CV Mendong Jaya',
        reviewerName: 'Katering Bu Nur',
        rating: 5,
        comment:
            'Kualitas besek mendong sangat rapi dan kuat. Sangat cocok untuk paket nasi kotak katering kami. Pelanggan banyak yang memuji karena ramah lingkungan!',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      Review(
        id: 2,
        supplierId: 2,
        supplierName: 'PT Pandan Lestari',
        reviewerName: 'Toko Kue Mama Dian',
        rating: 5,
        comment:
            'Kotak kue dari serat pandan aromanya wangi alami dan tahan rembes minyak. Packaging unik bikin penjualan kue kami meningkat!',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      Review(
        id: 3,
        supplierId: 3,
        supplierName: 'EcoPack Nusantara',
        reviewerName: 'Warung Kopi Senja',
        rating: 4,
        comment:
            'Gelas kertas compostable tebal dan tidak mudah bocor untuk kopi panas. Pengiriman cepat dan seller sangat komunikatif.',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Review(
        id: 4,
        supplierId: 1,
        supplierName: 'CV Mendong Jaya',
        reviewerName: 'Dapoer Sambal Nusantara',
        rating: 5,
        comment:
            'Puas banget ikut patungan kemasan kemarin. Pemasok ini kualitas barangnya juara dan sesuai deskripsi katalog.',
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
      ),
      Review(
        id: 5,
        supplierId: 4,
        supplierName: 'GreenWrap Bio',
        reviewerName: 'Snack Bar Organik',
        rating: 4,
        comment:
            'Pouch berbahan singkong bagus sekali, seal rapat dan kedap udara. Semoga kedepannya variasi ukurannya ditambah.',
        createdAt: DateTime.now().subtract(const Duration(days: 6)),
      ),
    ];
  }

  /// Mencoba mengambil ulasan dari backend API jika sudah tersedia.
  Future<void> _fetchReviewsFromApi() async {
    try {
      final request = context.read<CookieRequest>();
      final response = await request.get(apiUrl('/reviews/api/'));
      if (response is Map && response['results'] is List) {
        final list = (response['results'] as List)
            .cast<Map<String, dynamic>>()
            .map(Review.fromJson)
            .toList();
        if (list.isNotEmpty && mounted) {
          setState(() {
            _reviews = list;
          });
        }
      }
    } catch (_) {
      // Jika endpoint belum live / PWS sertifikat issue, tetap gunakan data ulasan lokal.
    }
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    await _fetchReviewsFromApi();
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  List<Review> get _filteredReviews {
    return _reviews.where((review) {
      final matchSupplier = _selectedSupplier == 'Semua Pemasok' ||
          review.supplierName.toLowerCase() == _selectedSupplier.toLowerCase();
      final matchRating = _selectedRatingFilter == null ||
          review.rating == _selectedRatingFilter;
      return matchSupplier && matchRating;
    }).toList();
  }

  double get _averageRating {
    if (_filteredReviews.isEmpty) return 0.0;
    final total = _filteredReviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / _filteredReviews.length;
  }

  void _showAddReviewModal() {
    String selectedSupplier = _supplierList[1];
    int selectedRating = 5;
    final commentController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tulis Ulasan Pemasok',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: WrapUpColors.navy,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Pilih Pemasok',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSupplier,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        items: _supplierList
                            .where((s) => s != 'Semua Pemasok')
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedSupplier = val);
                          }
                        },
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
                              star <= selectedRating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: Colors.amber.shade700,
                              size: 36,
                            ),
                            onPressed: () {
                              setModalState(() => selectedRating = star);
                            },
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
                        controller: commentController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText:
                              'Bagikan pengalaman Anda mengenai kualitas produk ramah lingkungan, kerapian, pengiriman, dll.',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ulasan tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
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
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              final newReview = Review(
                                id: DateTime.now().millisecondsSinceEpoch,
                                supplierId: _supplierList.indexOf(selectedSupplier),
                                supplierName: selectedSupplier,
                                reviewerName: 'UMKM Anda',
                                rating: selectedRating,
                                comment: commentController.text.trim(),
                                createdAt: DateTime.now(),
                              );

                              setState(() {
                                _reviews.insert(0, newReview);
                              });

                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Ulasan berhasil ditambahkan!'),
                                  backgroundColor: WrapUpColors.green,
                                ),
                              );
                            }
                          },
                          child: const Text(
                            'Kirim Ulasan',
                            style: TextStyle(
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
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredReviews;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review & Rating'),
      ),
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Card Ringkasan Rating
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _averageRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.bold,
                                      color: WrapUpColors.navy,
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(5, (i) {
                                      return Icon(
                                        i < _averageRating.round()
                                            ? Icons.star_rounded
                                            : Icons.star_border_rounded,
                                        color: Colors.amber.shade700,
                                        size: 20,
                                      );
                                    }),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${filtered.length} ulasan',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Column(
                                  children: [5, 4, 3, 2, 1].map((star) {
                                    final count = filtered
                                        .where((r) => r.rating == star)
                                        .length;
                                    final pct = filtered.isEmpty
                                        ? 0.0
                                        : count / filtered.length;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 1.5),
                                      child: Row(
                                        children: [
                                          Text(
                                            '$star',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.star_rounded,
                                              size: 13, color: Colors.amber),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: pct,
                                                minHeight: 6,
                                                backgroundColor:
                                                    WrapUpColors.cream,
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
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Filter Pemasok Dropdown
                  Row(
                    children: [
                      const Icon(Icons.filter_list,
                          size: 20, color: WrapUpColors.navy),
                      const SizedBox(width: 8),
                      const Text(
                        'Pemasok:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: WrapUpColors.navy,
                        ),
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
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: _selectedSupplier,
                              items: _supplierList
                                  .map((s) => DropdownMenuItem(
                                      value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedSupplier = val);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Filter Bintang (Chips)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: const Text('Semua Rating'),
                            selected: _selectedRatingFilter == null,
                            onSelected: (_) {
                              setState(() => _selectedRatingFilter = null);
                            },
                            selectedColor: WrapUpColors.lime,
                            checkmarkColor: WrapUpColors.navy,
                          ),
                        ),
                        for (int star in [5, 4, 3, 2, 1])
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
                              onSelected: (selected) {
                                setState(() {
                                  _selectedRatingFilter =
                                      selected ? star : null;
                                });
                              },
                              selectedColor: WrapUpColors.lime,
                              checkmarkColor: WrapUpColors.navy,
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Header List
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ulasan Pengguna (${filtered.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: WrapUpColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (filtered.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(Icons.rate_review_outlined,
                                size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada ulasan untuk filter ini.',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Coba ganti filter pemasok atau bintang di atas.',
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...filtered.map((review) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ReviewCard(review: review),
                        )),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: WrapUpColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Tulis Ulasan'),
        onPressed: _showAddReviewModal,
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;

  const _ReviewCard({required this.review});

  String _formatDate(DateTime d) {
    final months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reviewer Header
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
                        review.reviewerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _formatDate(review.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Star Rating
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber.shade700,
                      size: 18,
                    );
                  }),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Badge Nama Supplier
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: WrapUpColors.cream,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: WrapUpColors.lime.withValues(alpha: 0.5)),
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
                  Text(
                    'Pemasok: ${review.supplierName}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: WrapUpColors.navy,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Komentar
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
