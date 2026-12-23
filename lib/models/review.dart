/// Ulasan supplier dari endpoint /reviews/api/.
class Review {
  final int id;
  final int supplierId;
  final String supplierName;
  final int reviewerId;
  final String reviewerName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.reviewerId,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as int,
        supplierId: (json['supplier_id'] ?? json['supplier'] ?? 0) as int,
        supplierName: json['supplier_name'] as String? ?? 'Supplier',
        reviewerId: json['reviewer_id'] as int? ?? 0,
        reviewerName: json['reviewer'] as String? ??
            (json['reviewer_name'] as String? ?? 'Pengguna'),
        rating: (json['rating'] as num).toInt(),
        comment: json['comment'] as String? ?? '',
        createdAt:
            DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'reviewer_id': reviewerId,
        'reviewer': reviewerName,
        'rating': rating,
        'comment': comment,
        'created_at': createdAt.toIso8601String(),
      };

  static const _days = [
    '',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _months = [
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
    'Des',
  ];

  /// Format sesuai Figma: "Senin, 7 Des 2026 · 10:00".
  String get formattedDate {
    String two(int n) => n.toString().padLeft(2, '0');
    final dayName = _days[createdAt.weekday];
    final monthName = _months[createdAt.month];
    return '$dayName, ${createdAt.day} $monthName ${createdAt.year} · '
        '${two(createdAt.hour)}:${two(createdAt.minute)}';
  }

  /// Apakah ulasan ini milik user yang sedang login (data dari CookieRequest.jsonData).
  bool isOwnedBy(Map<String, dynamic> userData) {
    final rawId = userData['id'];
    final userId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (userId != null && reviewerId > 0) return userId == reviewerId;
    final username = userData['username'];
    return username != null && username == reviewerName;
  }
}

/// Supplier ringkas dari endpoint /suppliers/api/, dipakai untuk filter dan form ulasan.
class SupplierOption {
  final int id;
  final String businessName;

  const SupplierOption({required this.id, required this.businessName});

  factory SupplierOption.fromJson(Map<String, dynamic> json) => SupplierOption(
        id: json['id'] as int,
        businessName:
            json['business_name'] as String? ?? 'Supplier #${json['id']}',
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SupplierOption && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
