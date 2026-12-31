/// Peserta kampanye (komitmen satu UMKM) dari detail kampanye.
class Participant {
  final int id;
  final String username;
  final int qty;

  const Participant({
    required this.id,
    required this.username,
    required this.qty,
  });

  factory Participant.fromJson(Map<String, dynamic> json) => Participant(
    id: json['id'] as int,
    username: json['username'] as String,
    qty: json['qty'] as int,
  );
}

/// Kampanye patungan dari endpoint /groupbuy/api/campaigns/.
///
/// Daftar kampanye tidak membawa `participants`; detail kampanye membawanya.
class Campaign {
  final int id;
  final int product;
  final String productName;
  final String supplierName;
  final int targetQty;
  final String unitPrice;
  final int committedQty;
  final int progressPercent;
  final String status;
  final DateTime deadline;
  final String creator;
  final List<Participant> participants;

  const Campaign({
    required this.id,
    required this.product,
    required this.productName,
    required this.supplierName,
    required this.targetQty,
    required this.unitPrice,
    required this.committedQty,
    required this.progressPercent,
    required this.status,
    required this.deadline,
    required this.creator,
    this.participants = const [],
  });

  factory Campaign.fromJson(Map<String, dynamic> json) => Campaign(
    id: json['id'] as int,
    product: json['product'] as int,
    productName: json['product_name'] as String,
    supplierName: json['supplier_name'] as String,
    targetQty: json['target_qty'] as int,
    // DRF mengirim DecimalField sebagai string, misalnya "1500.00".
    unitPrice: json['unit_price'].toString(),
    committedQty: json['committed_qty'] as int,
    progressPercent: json['progress_percent'] as int,
    status: json['status'] as String,
    deadline: DateTime.parse(json['deadline'] as String).toLocal(),
    creator: json['creator'] as String,
    participants: [
      for (final p in (json['participants'] as List? ?? const []))
        Participant.fromJson(p as Map<String, dynamic>),
    ],
  );

  int get remainingQty => (targetQty - committedQty).clamp(0, targetQty);

  bool get isOpen => status == 'OPEN';

  /// Komitmen milik [username] di kampanye ini, atau null kalau belum bergabung.
  Participant? commitmentOf(String? username) {
    if (username == null) return null;
    for (final p in participants) {
      if (p.username == username) return p;
    }
    return null;
  }

  /// Label status dalam Bahasa Indonesia, sama seperti di situs web.
  String get statusLabel => switch (status) {
    'OPEN' => 'Terbuka',
    'LOCKED' => 'Terkunci',
    'FAILED' => 'Gagal',
    _ => status,
  };
}

/// Produk katalog yang bisa dipilih saat membuat kampanye (dari /catalog/api/products/).
class ProductOption {
  final int id;
  final String name;
  final String supplierName;
  final String price;
  final int minOrder;

  const ProductOption({
    required this.id,
    required this.name,
    required this.supplierName,
    required this.price,
    required this.minOrder,
  });

  factory ProductOption.fromJson(Map<String, dynamic> json) => ProductOption(
    id: json['id'] as int,
    name: json['name'] as String,
    supplierName: (json['supplier_name'] ?? '').toString(),
    price: json['price'].toString(),
    minOrder: json['min_order'] as int,
  );
}

/// Akun yang sedang login (dari /auth/api/me/).
class CurrentUser {
  final int id;
  final String username;
  final String role;
  final bool isAdmin;

  const CurrentUser({
    required this.id,
    required this.username,
    required this.role,
    this.isAdmin = false,
  });

  bool get isUmkm => role == 'UMKM';

  bool get isSupplier => role == 'SUPPLIER';

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: json['id'] as int,
    username: json['username'] as String,
    role: (json['role'] ?? '').toString(),
    isAdmin: json['is_admin'] == true || json['role'] == 'ADMIN',
  );
}
