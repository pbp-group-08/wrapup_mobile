/// Kampanye patungan dari endpoint /groupbuy/api/campaigns/.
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
      );

  int get remainingQty => (targetQty - committedQty).clamp(0, targetQty);

  /// Label status dalam Bahasa Indonesia, sama seperti di situs web.
  String get statusLabel => switch (status) {
        'OPEN' => 'Terbuka',
        'LOCKED' => 'Terkunci',
        'FAILED' => 'Gagal',
        _ => status,
      };
}
