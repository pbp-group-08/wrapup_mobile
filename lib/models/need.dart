/// Model kebutuhan kemasan dari endpoint /needs/api/needs/.
class Need {
  final int id;
  final String title;
  final String packagingType;
  final int quantity;
  final String province;
  final String city;
  final String description;
  final String status;
  final String author;
  final DateTime createdAt;

  const Need({
    required this.id,
    required this.title,
    required this.packagingType,
    required this.quantity,
    required this.province,
    required this.city,
    required this.description,
    required this.status,
    required this.author,
    required this.createdAt,
  });

  factory Need.fromJson(Map<String, dynamic> json) => Need(
        id: json['id'] as int? ?? 0,
        title: json['title'] as String? ?? '',
        packagingType: json['packaging_type'] as String? ?? '',
        quantity: json['quantity'] as int? ?? 0,
        province: json['province'] as String? ?? '',
        city: json['city'] as String? ?? '',
        description: json['description'] as String? ?? '',
        status: json['status'] as String? ?? 'OPEN',
        author: json['author'] as String? ?? '',
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
                DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'packaging_type': packagingType,
        'quantity': quantity,
        'province': province,
        'city': city,
        'description': description,
        'status': status,
        'author': author,
        'created_at': createdAt.toIso8601String(),
      };

  bool get isFulfilled => status == 'FULFILLED';

  String get statusLabel => isFulfilled ? 'Terpenuhi' : 'Mencari Supplier';

  String get formattedDate {
    final d = createdAt;
    const months = [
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
    final monthName = (d.month >= 1 && d.month <= 12) ? months[d.month] : '';
    return '${d.day} $monthName ${d.year}';
  }
}
