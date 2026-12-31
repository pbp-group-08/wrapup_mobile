import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/supplier.dart';
import 'package:wrapup_mobile/screens/home_page.dart';
import 'package:wrapup_mobile/screens/login_page.dart';
import 'package:wrapup_mobile/screens/reviews_page.dart';
import 'package:wrapup_mobile/screens/supplier_detail_page.dart';
import 'package:wrapup_mobile/screens/supplier_profile_page.dart';
import 'package:wrapup_mobile/screens/suppliers_page.dart';

/// tiruan cookierequest tanpa jaringan untuk menguji widget pemasok.
class FakeSupplierRequest extends CookieRequest {
  final Map<String, dynamic Function(Map<String, dynamic>? body)> routes;
  final List<String> fetched = [];
  final List<String> posted = [];

  FakeSupplierRequest(
    this.routes, {
    bool isLoggedIn = false,
    Map<String, dynamic> userData = const {},
  }) {
    loggedIn = isLoggedIn;
    jsonData = Map<String, dynamic>.from(userData);
  }

  dynamic _reply(String url, Map<String, dynamic>? body) {
    final path = Uri.parse(url).path;
    final handler = routes[path];
    if (handler == null) return {'error': 'Data tidak ditemukan.'};
    return handler(body);
  }

  @override
  Future<dynamic> get(String url) async {
    final uri = Uri.parse(url);
    fetched.add(uri.query.isEmpty ? uri.path : '${uri.path}?${uri.query}');
    return _reply(url, null);
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    posted.add(Uri.parse(url).path);
    final decoded = jsonDecode(data as String) as Map<String, dynamic>;
    return _reply(url, decoded);
  }

  @override
  Future<dynamic> login(String url, dynamic data) async {
    final body = data is Map ? Map<String, dynamic>.from(data) : null;
    posted.add(Uri.parse(url).path);
    final response = _reply(url, body);
    if (response is Map && response['status'] == true) {
      loggedIn = true;
      jsonData = Map<String, dynamic>.from(response);
    }
    return response;
  }

  @override
  Future<dynamic> logout(String url) async {
    posted.add(Uri.parse(url).path);
    loggedIn = false;
    jsonData = {};
    return {'status': true};
  }
}

Widget _wrap(CookieRequest request, Widget child) =>
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(home: child),
    );

void main() {
  final sampleSupplierJson = {
    'id': 3,
    'user': 12,
    'username': 'kraft_nusantara',
    'business_name': 'Kraft Nusantara',
    'description': 'Produsen kemasan kertas daur ulang food grade.',
    'province': 'Jawa Barat',
    'city': 'Bekasi',
    'address': 'Jl. Kemasan Hijau No. 10',
    'is_verified': true,
  };

  final unverifiedSupplierJson = {
    'id': 4,
    'user': 15,
    'username': 'bambu_lestari',
    'business_name': 'Bambu Lestari',
    'description': 'Anyaman besek bambu ramah lingkungan.',
    'province': 'DI Yogyakarta',
    'city': 'Sleman',
    'address': 'Jl. Kaliurang Km 8',
    'is_verified': false,
  };

  // uji model supplier
  group('Supplier Model Tests', () {
    test('Supplier.fromJson membaca response API suppliers dengan tepat', () {
      final supplier = Supplier.fromJson(sampleSupplierJson);

      expect(supplier.id, 3);
      expect(supplier.user, 12);
      expect(supplier.username, 'kraft_nusantara');
      expect(supplier.businessName, 'Kraft Nusantara');
      expect(
        supplier.description,
        'Produsen kemasan kertas daur ulang food grade.',
      );
      expect(supplier.province, 'Jawa Barat');
      expect(supplier.city, 'Bekasi');
      expect(supplier.address, 'Jl. Kemasan Hijau No. 10');
      expect(supplier.isVerified, isTrue);
      expect(supplier.locationLabel, 'Bekasi, Jawa Barat');
      expect(supplier.verificationLabel, 'Terverifikasi');
    });

    test('Supplier menangani status belum terverifikasi dan lokasi parsial', () {
      final supplier = Supplier.fromJson({
        ...unverifiedSupplierJson,
        'city': '',
      });

      expect(supplier.isVerified, isFalse);
      expect(supplier.verificationLabel, 'Belum Terverifikasi');
      expect(supplier.locationLabel, 'DI Yogyakarta');
    });

    test('Supplier.toJson mengembalikan map yang sesuai', () {
      final supplier = Supplier.fromJson(sampleSupplierJson);
      final json = supplier.toJson();

      expect(json['id'], 3);
      expect(json['business_name'], 'Kraft Nusantara');
      expect(json['is_verified'], isTrue);
    });
  });

  // uji widget halaman dan kartu pemasok
  group('Supplier Widgets Tests', () {
    testWidgets('SupplierCard menampilkan data pemasok dan merespons tap', (
      tester,
    ) async {
      final supplier = Supplier.fromJson(sampleSupplierJson);
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupplierCard(
              supplier: supplier,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Kraft Nusantara'), findsOneWidget);
      expect(find.text('Bekasi, Jawa Barat'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      expect(find.text('Detail Profil'), findsOneWidget);
      expect(find.text('Ulasan'), findsOneWidget);

      await tester.tap(find.text('Detail Profil'));
      expect(tapped, isTrue);
    });

    testWidgets(
      'SuppliersPage memuat daftar dari API dan menyembunyikan tombol Kelola Profil Saya untuk non-supplier',
      (tester) async {
        final request = FakeSupplierRequest({
          '/suppliers/api/': (_) => {
                'results': [sampleSupplierJson, unverifiedSupplierJson],
              },
        });

        await tester.pumpWidget(_wrap(request, const SuppliersPage()));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Supplier'), findsOneWidget);
        expect(find.text('Kraft Nusantara'), findsOneWidget);
        expect(find.text('Bambu Lestari'), findsOneWidget);
        expect(find.text('Belum Verifikasi'), findsOneWidget);
        expect(find.text('Kelola Profil Saya'), findsNothing);
        expect(request.fetched, contains('/suppliers/api/'));
      },
    );

    testWidgets(
      'SuppliersPage menampilkan tombol Kelola Profil Saya untuk akun SUPPLIER',
      (tester) async {
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/': (_) => {
                  'results': [sampleSupplierJson],
                },
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(_wrap(request, const SuppliersPage()));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Profil Saya'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
      },
    );

    testWidgets(
      'SupplierDetailPage menampilkan detail pemasok, tombol Lihat Ulasan, dan aksi edit untuk pemilik',
      (tester) async {
        final supplier = Supplier.fromJson(sampleSupplierJson);
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/3/': (_) => sampleSupplierJson,
            '/suppliers/api/': (_) => {
                  'results': [sampleSupplierJson],
                },
            '/reviews/api/': (_) => {'results': []},
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(
          _wrap(
            request,
            SupplierDetailPage(
              supplierId: supplier.id,
              initialSupplier: supplier,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Daftar Supplier'), findsOneWidget);
        expect(find.text('Kraft Nusantara'), findsOneWidget);
        expect(find.text('Jl. Kemasan Hijau No. 10'), findsOneWidget);
        expect(find.text('Lihat Ulasan'), findsOneWidget);
        expect(find.text('Ubah Profil'), findsOneWidget);
        expect(find.text('Hapus Profil'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat Ulasan'));
        await tester.tap(find.text('Lihat Ulasan'));
        await tester.pumpAndSettle();

        expect(find.byType(ReviewsPage), findsOneWidget);
      },
    );

    testWidgets(
      'SupplierProfilePage menampilkan form buat profil baru dan mengirim ke API',
      (tester) async {
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/profile/': (body) {
              if (body == null) {
                return {'error': 'Profil supplier belum dibuat.'};
              }
              return {
                'id': 9,
                'user': 20,
                'username': 'sup_baru',
                ...body,
                'is_verified': false,
              };
            },
          },
          isLoggedIn: true,
          userData: {'id': 20, 'username': 'sup_baru', 'role': 'SUPPLIER'},
        );

        await tester.pumpWidget(_wrap(request, const SupplierProfilePage()));
        await tester.pumpAndSettle();

        expect(find.text('Buat Profil Supplier'), findsOneWidget);
        expect(find.text('Nama Usaha *'), findsOneWidget);
        expect(find.text('Buat Profil'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('field_business_name')),
          'Mendong Jaya',
        );
        await tester.enterText(
          find.byKey(const ValueKey('field_description')),
          'Kemasan serat mendong.',
        );
        await tester.enterText(
          find.byKey(const ValueKey('field_province')),
          'Jawa Tengah',
        );
        await tester.enterText(
          find.byKey(const ValueKey('field_city')),
          'Solo',
        );
        await tester.enterText(
          find.byKey(const ValueKey('field_address')),
          'Jl. Slamet Riyadi No. 1',
        );

        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Buat Profil'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buat Profil'));
        await tester.pumpAndSettle();

        expect(request.posted, contains('/suppliers/api/profile/'));
      },
    );

    testWidgets(
      'LoginPage menyembunyikan form login saat pengguna sudah masuk',
      (tester) async {
        final request = FakeSupplierRequest(
          {},
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(_wrap(request, const LoginPage()));
        await tester.pumpAndSettle();

        expect(find.text('Akun Saya'), findsOneWidget);
        expect(find.text('Masuk sebagai kraft_nusantara'), findsOneWidget);
        expect(find.text('Keluar'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Masuk'), findsNothing);
      },
    );

    testWidgets(
      'LoginPage menampilkan field figma untuk masuk dan daftar akun',
      (tester) async {
        final request = FakeSupplierRequest({});

        await tester.pumpWidget(_wrap(request, const LoginPage()));
        await tester.pumpAndSettle();

        expect(find.text('Username *'), findsOneWidget);
        expect(find.text('Password *'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
        expect(find.text('Belum punya akun? Daftar'), findsOneWidget);

        await tester.tap(find.text('Belum punya akun? Daftar'));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Akun'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
        expect(find.text('Peran *'), findsOneWidget);
        expect(find.text('Ulangi Password *'), findsOneWidget);

        // buka picker peran dari wrapup_sheets dan pilih supplier
        await tester.tap(find.byKey(const ValueKey('auth_role')));
        await tester.pumpAndSettle();

        expect(find.text('Pilih Peran'), findsOneWidget);
        await tester.tap(find.text('Supplier'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('auth_role')),
            matching: find.text('Supplier'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tombol menu membuka panel wrapup di daftar, detail, dan profil supplier',
      (tester) async {
        final supplier = Supplier.fromJson(sampleSupplierJson);
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/': (_) => {
                  'results': [sampleSupplierJson],
                },
            '/suppliers/api/3/': (_) => sampleSupplierJson,
            '/suppliers/api/profile/': (_) => sampleSupplierJson,
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(_wrap(request, const SuppliersPage()));
        await tester.pumpAndSettle();
        expect(find.text('Patungan'), findsNothing);
        await tester.tap(find.byKey(const Key('wrapup-menu-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
        expect(find.text('Patungan Beli'), findsNothing);
        Navigator.of(
          tester.element(find.byKey(const Key('wrapup-menu-panel'))),
        ).pop();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _wrap(
            request,
            SupplierDetailPage(
              supplierId: supplier.id,
              initialSupplier: supplier,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('wrapup-menu-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
        Navigator.of(
          tester.element(find.byKey(const Key('wrapup-menu-panel'))),
        ).pop();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _wrap(
            request,
            SupplierProfilePage(initialProfile: supplier),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('wrapup-menu-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
      },
    );

    testWidgets(
      'header menyembunyikan username panjang pada layar sempit 320px tanpa overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final request = FakeSupplierRequest(
          {
            '/suppliers/api/': (_) => {
                  'results': [sampleSupplierJson],
                },
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'SUPPLIER_NAMA_SANGAT_PANJANG',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(_wrap(request, const SuppliersPage()));
        await tester.pumpAndSettle();

        expect(find.text('SUPPLIER_NAMA_SANGAT_PANJANG'), findsNothing);
        expect(find.text('S'), findsOneWidget);
      },
    );

    testWidgets(
      'LoginPage kembali ke halaman asal setelah login',
      (tester) async {
        final loginReq = FakeSupplierRequest({
          '/auth/api/login/': (_) => {
                'status': true,
                'username': 'kraft_nusantara',
                'role': 'SUPPLIER',
              },
        });

        await tester.pumpWidget(
          _wrap(
            loginReq,
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
                  child: const Text('Halaman Lama'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Halaman Lama'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('auth_username')),
          'kraft_nusantara',
        );
        await tester.enterText(
          find.byKey(const ValueKey('auth_password')),
          'rahasia123',
        );
        final loginBtn = find.widgetWithText(FilledButton, 'Masuk');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pumpAndSettle();

        expect(find.byType(LoginPage), findsNothing);
        expect(find.byType(HomePage), findsNothing);
        expect(find.text('Halaman Lama'), findsOneWidget);
      },
    );

    testWidgets(
      'Setelah logout tampil form login dengan Beranda di bawahnya',
      (tester) async {
        final logoutReq = FakeSupplierRequest(
          {},
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(
          _wrap(
            logoutReq,
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
                  child: const Text('Halaman Lama'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Halaman Lama'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();

        expect(logoutReq.loggedIn, isFalse);
        expect(find.byKey(const ValueKey('auth_password')), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.text('Halaman Lama'), findsNothing);
        expect(
          Navigator.canPop(tester.element(find.byType(HomePage))),
          isFalse,
        );
      },
    );

    testWidgets(
      'hapus profil dari Detail -> Ubah Profil menutup halaman detail dengan hasil true',
      (tester) async {
        final supplier = Supplier.fromJson(sampleSupplierJson);
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/3/': (_) => sampleSupplierJson,
            '/suppliers/api/3/delete/': (_) => {'status': true},
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );
        Object? detailResult;

        await tester.pumpWidget(
          _wrap(
            request,
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    detailResult = await Navigator.push<Object?>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SupplierDetailPage(
                          supplierId: supplier.id,
                          initialSupplier: supplier,
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Detail'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ubah Profil'));
        await tester.tap(find.text('Ubah Profil'));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Hapus Profil'));
        await tester.tap(find.text('Hapus Profil'));
        await tester.pumpAndSettle();

        // konfirmasi penghapusan pada bottom sheet
        await tester.tap(find.text('Hapus Profil').last);
        await tester.pumpAndSettle();

        expect(find.byType(SupplierDetailPage), findsNothing);
        expect(detailResult, isTrue);
      },
    );

    testWidgets(
      'SupplierProfilePage dengan initialProfile tidak menimpa ketikan pengguna',
      (tester) async {
        final supplier = Supplier.fromJson(sampleSupplierJson);
        final request = FakeSupplierRequest(
          {
            '/suppliers/api/profile/': (_) => {
                  ...sampleSupplierJson,
                  'business_name': 'Nama Lama Server',
                },
          },
          isLoggedIn: true,
          userData: {
            'id': 12,
            'username': 'kraft_nusantara',
            'role': 'SUPPLIER',
          },
        );

        await tester.pumpWidget(
          _wrap(request, SupplierProfilePage(initialProfile: supplier)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('field_business_name')),
          'Nama Baru Pengguna',
        );
        await tester.pumpAndSettle();

        expect(find.text('Nama Baru Pengguna'), findsOneWidget);
        expect(request.fetched, isNot(contains('/suppliers/api/profile/')));
      },
    );
  });
}
