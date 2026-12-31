import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';

/// Berubah setiap login atau logout. `CookieRequest` tidak memberi tahu perubahan, jadi
/// `WrapUpApp` memakai ini supaya semua halaman yang memakai `context.watch<CookieRequest>()`
/// ikut diperbarui, termasuk halaman di bawah halaman login.
final sessionChanges = ValueNotifier<int>(0);

/// Pulihkan data akun saat aplikasi dibuka.
///
/// `CookieRequest` menyimpan cookie session di perangkat, jadi setelah aplikasi ditutup
/// dan dibuka lagi `loggedIn` tetap true. Tetapi `jsonData` (username, role, id) hanya
/// terisi saat `login()` dipanggil, sehingga kosong setelah restart. Halaman yang membaca
/// `request.jsonData` (pemilik ulasan, kebutuhan, nama di halaman Masuk) jadi salah.
///
/// Fungsi ini mengambil data akun dari `/auth/api/me/` dan mengisi `jsonData`.
/// Kalau session di server sudah kedaluwarsa, `loggedIn` dibuat false supaya aplikasi
/// menampilkan keadaan belum login. Kalau server tidak terjangkau, keadaan dibiarkan.
Future<void> restoreSession(
  CookieRequest request, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  await request.init();
  if (!request.loggedIn) return;
  try {
    final response = await request
        .get(apiUrl('/auth/api/me/'))
        .timeout(timeout);
    if (response is Map && response['username'] != null) {
      request.jsonData = Map<String, dynamic>.from(response);
    } else if (response is Map && response['error'] != null) {
      request.loggedIn = false;
      request.jsonData = {};
    }
  } on TimeoutException {
    // Server lambat: lanjut tanpa data akun, halaman akan memuat ulang sendiri.
  } catch (_) {
    // Tidak ada koneksi: sama seperti di atas.
  }
}
