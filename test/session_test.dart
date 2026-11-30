import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:wrapup_mobile/services/session.dart';

/// CookieRequest palsu: seolah ada cookie session tersimpan di perangkat.
class StoredSessionRequest extends CookieRequest {
  final Future<dynamic> Function() me;
  final List<String> fetched = [];

  StoredSessionRequest({required bool hasCookie, required this.me}) {
    loggedIn = hasCookie;
  }

  @override
  Future init() async {
    initialized = true;
  }

  @override
  Future<dynamic> get(String url) {
    fetched.add(Uri.parse(url).path);
    return me();
  }
}

void main() {
  test('Cookie tersimpan: jsonData diisi dari /auth/api/me/', () async {
    final request = StoredSessionRequest(
      hasCookie: true,
      me: () async => {
        'id': 4,
        'username': 'umkm1',
        'email': '',
        'role': 'UMKM',
      },
    );

    await restoreSession(request);

    expect(request.fetched, ['/auth/api/me/']);
    expect(request.loggedIn, isTrue);
    expect(request.jsonData['username'], 'umkm1');
    expect(request.jsonData['role'], 'UMKM');
    expect(request.jsonData['id'], 4);
  });

  test('Session kedaluwarsa di server: dianggap belum login', () async {
    final request = StoredSessionRequest(
      hasCookie: true,
      me: () async => {'error': 'Perlu login.'},
    );

    await restoreSession(request);

    expect(request.loggedIn, isFalse);
    expect(request.jsonData, isEmpty);
  });

  test('Belum pernah login: tidak memanggil server', () async {
    final request = StoredSessionRequest(hasCookie: false, me: () async => {});

    await restoreSession(request);

    expect(request.fetched, isEmpty);
    expect(request.loggedIn, isFalse);
  });

  test(
    'Server lambat: aplikasi tetap jalan dan keadaan login dibiarkan',
    () async {
      final request = StoredSessionRequest(
        hasCookie: true,
        me: () => Completer<dynamic>().future, // tidak pernah selesai
      );

      await restoreSession(request, timeout: const Duration(milliseconds: 50));

      expect(request.loggedIn, isTrue);
      expect(request.jsonData, isEmpty);
    },
  );

  test('Tidak ada koneksi: tidak crash', () async {
    final request = StoredSessionRequest(
      hasCookie: true,
      me: () async => throw Exception('SocketException'),
    );

    await restoreSession(request);

    expect(request.loggedIn, isTrue);
  });
}
