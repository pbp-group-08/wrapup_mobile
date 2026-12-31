/// model profil pemasok dari endpoint /suppliers/api/.
class Supplier {
  final int id;
  final int user;
  final String username;
  final String businessName;
  final String description;
  final String province;
  final String city;
  final String address;
  final bool isVerified;

  const Supplier({
    required this.id,
    required this.user,
    required this.username,
    required this.businessName,
    required this.description,
    required this.province,
    required this.city,
    required this.address,
    required this.isVerified,
  });

  // ubah nilai dinamis ke int secara aman
  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: _parseInt(json['id']),
        user: _parseInt(json['user']),
        username: (json['username'] ?? '').toString(),
        businessName: (json['business_name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        province: (json['province'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
        isVerified: json['is_verified'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user': user,
        'username': username,
        'business_name': businessName,
        'description': description,
        'province': province,
        'city': city,
        'address': address,
        'is_verified': isVerified,
      };

  /// label lokasi gabungan kota dan provinsi.
  String get locationLabel {
    final cleanCity = city.trim();
    final cleanProvince = province.trim();
    if (cleanCity.isNotEmpty && cleanProvince.isNotEmpty) {
      return '$cleanCity, $cleanProvince';
    }
    if (cleanCity.isNotEmpty) return cleanCity;
    if (cleanProvince.isNotEmpty) return cleanProvince;
    return '-';
  }

  /// Semua data wajib sudah diisi; sama dengan syarat tambah produk di server.
  bool get isComplete => [
        businessName,
        description,
        province,
        city,
        address,
      ].every((value) => value.trim().isNotEmpty);

  /// label status verifikasi supplier.
  String get verificationLabel =>
      isVerified ? 'Terverifikasi' : 'Belum Terverifikasi';
}
