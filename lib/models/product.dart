/// Model produk kemasan ramah lingkungan dari endpoint /catalog/api/products/.
class Product {
  final int id;
  final int supplier;
  final String supplierName;
  final String name;
  final int materialId;
  final String materialName;
  final double price;
  final int minOrder;
  final String description;

  const Product({
    required this.id,
    required this.supplier,
    required this.supplierName,
    required this.name,
    required this.materialId,
    required this.materialName,
    required this.price,
    required this.minOrder,
    required this.description,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int? ?? 0,
      supplier: json['supplier'] as int? ?? 0,
      supplierName: json['supplier_name'] as String? ?? 'Supplier',
      name: json['name'] as String? ?? '',
      materialId: json['material_id'] as int? ?? 0,
      materialName: json['material_name'] as String? ?? '',
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      minOrder: (json['min_order'] is num)
          ? (json['min_order'] as num).toInt()
          : int.tryParse(json['min_order']?.toString() ?? '1') ?? 1,
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplier': supplier,
        'supplier_name': supplierName,
        'name': name,
        'material_id': materialId,
        'material_name': materialName,
        'price': price,
        'min_order': minOrder,
        'description': description,
      };

  /// Format harga dalam Rupiah (contoh: Rp1.200)
  String get formattedPrice {
    final intPrice = price.round();
    final str = intPrice.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp$buffer';
  }
}

/// Daftar pilihan material yang tersedia di sistem katalog.
class MaterialOption {
  final int id;
  final String name;

  const MaterialOption({required this.id, required this.name});

  static const List<MaterialOption> defaults = [
    MaterialOption(id: 1, name: 'Besek Bambu'),
    MaterialOption(id: 2, name: 'Sedotan Bambu'),
    MaterialOption(id: 3, name: 'Kertas Kraft Daur Ulang'),
    MaterialOption(id: 4, name: 'Karton Daur Ulang'),
    MaterialOption(id: 5, name: 'Anyaman Mendong'),
    MaterialOption(id: 6, name: 'Anyaman Pandan'),
    MaterialOption(id: 7, name: 'Daun Pisang'),
    MaterialOption(id: 8, name: 'Janur (Daun Kelapa Muda)'),
    MaterialOption(id: 9, name: 'Piring Bagasse (Ampas Tebu)'),
    MaterialOption(id: 10, name: 'Sabut Kelapa (Coco Fiber)'),
  ];
}