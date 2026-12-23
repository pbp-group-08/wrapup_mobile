import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/campaign.dart';
import '../models/product.dart';

/// Pesan error dari web service, siap ditampilkan ke pengguna.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;

  /// Pesan dari balasan gagal standar `wrapup/api.py`, atau null kalau balasannya sukses.
  ///
  /// Format gagal: `{"error": "..."}` atau `{"errors": {"field": ["..."]}}`.
  static String? messageOf(dynamic response) {
    if (response is! Map) return null;
    final error = response['error'];
    if (error != null) return error.toString();
    final errors = response['errors'];
    if (errors is Map) {
      final parts = <String>[];
      errors.forEach((field, messages) {
        final text = messages is List
            ? messages.join(' ')
            : messages.toString();
        // Pesan dari server sudah berbahasa Indonesia, jadi nama field tidak ditampilkan.
        parts.add(text);
      });
      return parts.join('\n');
    }
    return null;
  }
}

/// Semua panggilan endpoint DRF modul Patungan Beli.
class GroupbuyApi {
  final CookieRequest request;

  const GroupbuyApi(this.request);

  Future<dynamic> _get(String path) async =>
      _check(await request.get(apiUrl(path)));

  Future<dynamic> _post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async => _check(await request.postJson(apiUrl(path), jsonEncode(body)));

  dynamic _check(dynamic response) {
    final message = ApiException.messageOf(response);
    if (message != null) throw ApiException(message);
    return response;
  }

  /// Daftar kampanye. [status]: OPEN, LOCKED, atau FAILED. [mine]: hanya kampanye yang saya ikuti.
  /// [materialId] dan [foodGrade] menyaring berdasarkan produk, sama seperti filter di web.
  Future<List<Campaign>> campaigns({
    String? status,
    bool mine = false,
    String query = '',
    int? materialId,
    bool foodGrade = false,
  }) async {
    final params = {
      'status': ?status,
      if (mine) 'mine': '1',
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (materialId != null) 'material': '$materialId',
      if (foodGrade) 'food_grade': '1',
    };
    final suffix = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final response = await _get('/groupbuy/api/campaigns/$suffix');
    return [
      for (final item in response['results'] as List)
        Campaign.fromJson(item as Map<String, dynamic>),
    ];
  }

  /// Kampanye atas produk milik supplier yang login; yang Terkunci paling atas.
  Future<List<Campaign>> supplierCampaigns() async {
    final response = await _get('/groupbuy/api/supplier/campaigns/');
    return [
      for (final item in response['results'] as List)
        Campaign.fromJson(item as Map<String, dynamic>),
    ];
  }

  /// Material dari server, sama dengan pilihan filter di web. Daftar bawaan aplikasi
  /// dipakai kalau server tidak bisa dihubungi.
  Future<List<MaterialOption>> materials() async {
    try {
      final response = await _get('/mock-api/materials/');
      final results = [
        for (final item in response['results'] as List)
          MaterialOption(id: item['id'] as int, name: item['name'] as String),
      ];
      return results.isEmpty ? MaterialOption.defaults : results;
    } catch (_) {
      return MaterialOption.defaults;
    }
  }

  Future<Campaign> campaign(int id) async =>
      Campaign.fromJson(await _get('/groupbuy/api/campaigns/$id/'));

  Future<Campaign> create({
    required int productId,
    required int myQty,
    required DateTime deadline,
  }) async => Campaign.fromJson(
    await _post('/groupbuy/api/campaigns/create/', {
      'product': productId,
      'my_qty': myQty,
      'deadline': deadline.toUtc().toIso8601String(),
    }),
  );

  /// Gabung ke kampanye, atau ubah jumlah komitmen kalau sudah bergabung.
  Future<Campaign> join(int campaignId, int qty) async => Campaign.fromJson(
    await _post('/groupbuy/api/campaigns/$campaignId/join/', {'qty': qty}),
  );

  Future<Campaign> updateDeadline(int campaignId, DateTime deadline) async =>
      Campaign.fromJson(
        await _post('/groupbuy/api/campaigns/$campaignId/update/', {
          'deadline': deadline.toUtc().toIso8601String(),
        }),
      );

  Future<void> delete(int campaignId) async {
    await _post('/groupbuy/api/campaigns/$campaignId/delete/');
  }

  /// Batalkan komitmen. Hasilnya null kalau kampanyenya ikut terhapus (pembuat membatalkan).
  Future<Campaign?> cancelCommitment(int commitmentId) async {
    final response = await _post(
      '/groupbuy/api/commitments/$commitmentId/cancel/',
    );
    if (response is Map && response['campaign_deleted'] != null) return null;
    return Campaign.fromJson(response as Map<String, dynamic>);
  }

  /// Akun yang sedang login, atau null kalau belum login.
  Future<CurrentUser?> currentUser() async {
    final response = await request.get(apiUrl('/auth/api/me/'));
    if (ApiException.messageOf(response) != null || response is! Map) {
      return null;
    }
    return CurrentUser.fromJson(response.cast<String, dynamic>());
  }

  Future<List<ProductOption>> products() async {
    final response = await _get('/catalog/api/products/');
    return [
      for (final item in response['results'] as List)
        ProductOption.fromJson(item as Map<String, dynamic>),
    ];
  }
}
