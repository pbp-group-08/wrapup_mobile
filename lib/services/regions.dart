import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';

/// Provinsi atau kota/kabupaten dari wilayah.id, lewat server WrapUp.
class Region {
  final String code;
  final String name;

  const Region({required this.code, required this.name});
}

/// Kosong kalau server atau wilayah.id tidak bisa dihubungi.
Future<List<Region>> _fetch(CookieRequest request, String path) async {
  try {
    final response = await request.get(apiUrl(path));
    return [
      for (final item in response['data'] as List)
        Region(code: item['code'].toString(), name: item['name'].toString()),
    ];
  } catch (_) {
    return const [];
  }
}

Future<List<Region>> fetchProvinces(CookieRequest request) =>
    _fetch(request, '/needs/api/provinces/');

Future<List<Region>> fetchCities(CookieRequest request, String provinceCode) =>
    _fetch(request, '/needs/api/cities/$provinceCode/');
