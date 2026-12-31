import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/product.dart';

/// Material dari server, sama dengan pilihan di web. Daftar bawaan aplikasi dipakai kalau
/// server tidak bisa dihubungi.
Future<List<MaterialOption>> fetchMaterials(CookieRequest request) async {
  try {
    final response = await request.get(apiUrl('/mock-api/materials/'));
    final results = [
      for (final item in response['results'] as List)
        MaterialOption(id: item['id'] as int, name: item['name'] as String),
    ];
    return results.isEmpty ? MaterialOption.defaults : results;
  } catch (_) {
    return MaterialOption.defaults;
  }
}
