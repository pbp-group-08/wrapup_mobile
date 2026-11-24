/// Model ulasan dan rating untuk pemasok dari endpoint /reviews/api/.
class Review {
  final int id;
  final int supplierId;
  final String supplierName;
  final String reviewerName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as int? ?? 0,
        supplierId: json['supplier'] as int? ?? (json['supplier_id'] as int? ?? 0),
        supplierName: json['supplier_name'] as String? ?? 'Pemasok',
        reviewerName: json['user'] as String? ??
            (json['reviewer_name'] as String? ??
                (json['user_username'] as String? ?? 'Pengguna')),
        rating: (json['rating'] as num?)?.toInt() ?? 5,
        comment: json['comment'] as String? ??
            (json['review_text'] as String? ?? ''),
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
                DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplier': supplierId,
        'supplier_name': supplierName,
        'reviewer_name': reviewerName,
        'rating': rating,
        'comment': comment,
        'created_at': createdAt.toIso8601String(),
      };
}
