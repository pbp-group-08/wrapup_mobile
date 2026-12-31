import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:wrapup_mobile/main.dart';
import 'package:wrapup_mobile/models/need.dart';
import 'package:wrapup_mobile/models/product.dart';
import 'package:wrapup_mobile/screens/admin_page.dart';
import 'package:wrapup_mobile/screens/catalog_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_detail_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_form_page.dart';
import 'package:wrapup_mobile/screens/login_page.dart';
import 'package:wrapup_mobile/screens/need_detail_page.dart';
import 'package:wrapup_mobile/screens/need_form_page.dart';
import 'package:wrapup_mobile/screens/needs_page.dart';
import 'package:wrapup_mobile/screens/product_detail_page.dart';
import 'package:wrapup_mobile/screens/product_form_page.dart';
import 'package:wrapup_mobile/screens/supplier_profile_page.dart';

import 'groupbuy_test.dart' show FakeRequest, detailJson, usePhoneScreen, wrap;

typedef Routes = Map<String, dynamic Function(Map<String, dynamic>?)>;

const _umkm = {'id': 7, 'username': 'umkm2', 'email': '', 'role': 'UMKM'};
const _supplier = {'id': 9, 'username': 'eco', 'email': '', 'role': 'SUPPLIER'};
const _admin = {'id': 1, 'username': 'admin', 'email': '', 'role': 'ADMIN'};

const _need = {
  'id': 10,
  'title': 'Butuh paper bag',
  'packaging_type': 'Paper bag',
  'quantity': 100,
  'province': 'Jawa Barat',
  'city': 'Kota Bogor',
  'description': 'Tahan minyak',
  'status': 'OPEN',
  'author': 'umkm1',
  'created_at': '2026-10-06T15:00:00+07:00',
};

const _product = {
  'id': 3,
  'supplier': 10,
  'supplier_name': 'Eco Pack Jaya',
  'name': 'Besek Bambu',
  'material_id': 1,
  'material_name': 'Besek Bambu',
  'price': 1200.5,
  'min_order': 100,
  'description': '',
};

Map<String, dynamic> _supplierJson(int id, String name, bool verified) => {
  'id': id,
  'user': id,
  'username': 'user$id',
  'business_name': name,
  'description': 'Kemasan',
  'province': verified ? 'Jawa Barat' : '',
  'city': verified ? 'Bogor' : '',
  'address': 'Jl. A',
  'is_verified': verified,
};

/// Seperti CookieRequest asli: login mengisi data akun, logout mengosongkannya.
class _Request extends FakeRequest {
  final Map<String, dynamic>? loginAs;

  _Request(super.routes, {Map<String, dynamic>? user, this.loginAs}) {
    if (user != null) _setUser(user);
  }

  void _setUser(Map<String, dynamic> user) {
    loggedIn = true;
    jsonData = Map<String, dynamic>.from(user);
  }

  @override
  Future<dynamic> get(String url) async =>
      Uri.parse(url).path == '/auth/api/me/'
      ? (loggedIn ? jsonData : {'error': 'Perlu login.'})
      : super.get(url);

  @override
  Future<dynamic> login(String url, dynamic data) async {
    _setUser(loginAs!);
    return {...loginAs!, 'status': true};
  }
}

Future<void> _show(WidgetTester tester, CookieRequest r, Widget page) async {
  usePhoneScreen(tester);
  await tester.pumpWidget(wrap(r, page));
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('auth_username')), 'x');
  await tester.enterText(find.byKey(const ValueKey('auth_password')), 'y');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  group('Login', () {
    testWidgets('Tamu: Mulai Sekarang membuka daftar akun, lalu Beranda '
        'langsung mengenali akun yang baru login', (tester) async {
      usePhoneScreen(tester);
      final request = _Request({}, loginAs: _umkm);
      await tester.pumpWidget(WrapUpApp(request: request));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai Sekarang'));
      await tester.pumpAndSettle();
      final page = tester.widget<LoginPage>(find.byType(LoginPage));
      expect(page.register, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      await _login(tester);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.text('Log In'), findsNothing);
      expect(find.byKey(const Key('wrapup-account-button')), findsOneWidget);
    });

    testWidgets('Login dari detail kampanye kembali ke kampanye itu', (
      tester,
    ) async {
      final request = _Request({
        '/groupbuy/api/campaigns/1/': (_) => detailJson(
          participants: [
            {'id': 21, 'username': 'umkm1', 'qty': 200},
          ],
        ),
      }, loginAs: _umkm);
      await _show(tester, request, const GroupbuyDetailPage(campaignId: 1));
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();
      await _login(tester);
      expect(find.byType(GroupbuyDetailPage), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Login'), findsNothing);
      expect(find.text('Log In'), findsNothing);
    });
  });

  group('Verifikasi supplier', () {
    testWidgets('Admin memberi dan mencabut verifikasi', (tester) async {
      final verified = {4: false, 5: true};
      Object? sent;
      final request = _Request({
        '/suppliers/api/': (_) => {
          'results': [
            _supplierJson(4, 'Bambu Lestari', verified[4]!),
            _supplierJson(5, 'Kraft Nusantara', verified[5]!),
          ],
        },
        for (final id in [4, 5])
          '/suppliers/api/$id/verify/': (body) {
            sent = body;
            verified[id] = body!['is_verified'] as bool;
            return _supplierJson(id, 'X', verified[id]!);
          },
      }, user: _admin);
      await _show(tester, request, const AdminPage());
      await tester.tap(find.text('Verifikasi Supplier'));
      await tester.pumpAndSettle();
      expect(request.fetched, contains('/suppliers/api/?all=1'));
      expect(find.text('Profil belum lengkap'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Verifikasi'));
      await tester.pumpAndSettle();
      expect(sent, {'is_verified': true});
      expect(find.text('Cabut Verifikasi'), findsNWidgets(2));

      await tester.tap(find.text('Cabut Verifikasi').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cabut verifikasi'));
      await tester.pumpAndSettle();
      expect(sent, {'is_verified': false});
      expect(verified, {4: true, 5: false});
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Pesan server tampil kalau ditolak', (tester) async {
      final request = _Request({
        '/suppliers/api/': (_) => {
          'results': [_supplierJson(4, 'Bambu Lestari', false)],
        },
        '/suppliers/api/4/verify/': (_) => {'error': 'Hanya admin.'},
      }, user: _admin);
      await _show(tester, request, const AdminPage());
      await tester.tap(find.text('Verifikasi Supplier'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Verifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Hanya admin.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Verifikasi'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('Kebutuhan', () {
    final Routes regions = {
      '/needs/api/provinces/': (_) => {
        'data': [
          {'code': '32', 'name': 'Jawa Barat'},
          {'code': '33', 'name': 'Jawa Tengah'},
        ],
      },
      '/needs/api/cities/32/': (_) => {
        'data': [
          {'code': '32.71', 'name': 'Kota Bogor'},
        ],
      },
      '/needs/api/cities/33/': (_) => {
        'data': [
          {'code': '33.74', 'name': 'Kota Semarang'},
        ],
      },
    };

    testWidgets('Admin melihat Hapus saja dan bisa menghapus', (tester) async {
      final request = _Request({
        '/needs/api/needs/10/': (_) => _need,
        '/needs/api/needs/10/delete/': (_) => {'deleted': 10},
      }, user: _admin);
      await _show(
        tester,
        request,
        NeedDetailPage(needId: 10, initialNeed: Need.fromJson(_need)),
      );
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Tandai Terpenuhi'), findsNothing);
      await tester.tap(find.text('Hapus Kebutuhan (Admin)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kebutuhan dari umkm1'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Kebutuhan'));
      await tester.pumpAndSettle();
      expect(request.posted, ['/needs/api/needs/10/delete/']);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Tamu mendapat tombol login, UMKM lain tidak', (tester) async {
      for (final (user, count) in [(null, 1), (_umkm, 0)]) {
        final request = _Request({
          '/needs/api/needs/10/': (_) => _need,
        }, user: user);
        await _show(tester, request, const NeedDetailPage(needId: 10));
        expect(find.text('Login untuk Merespons'), findsNWidgets(count));
        expect(find.text('Hapus Kebutuhan (Admin)'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Admin tidak bisa posting; filter wilayah bisa direset', (
      tester,
    ) async {
      final request = _Request({
        '/needs/api/needs/': (_) => {'results': []},
        ...regions,
      }, user: _admin);
      await _show(tester, request, const NeedsPage());
      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.tap(find.text('Semua wilayah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jawa Tengah'));
      await tester.pumpAndSettle();
      expect(request.fetched.last, '/needs/api/needs/?province=Jawa+Tengah');
      expect(find.text('Jawa Tengah'), findsOneWidget);
      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(request.fetched.last, '/needs/api/needs/');
    });

    testWidgets('Form: ganti provinsi mengosongkan kota', (tester) async {
      final request = _Request(regions, user: _umkm);
      await _show(tester, request, NeedFormPage(need: Need.fromJson(_need)));
      expect(find.text('Kota Bogor'), findsOneWidget);
      await tester.tap(find.text('Jawa Barat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jawa Tengah'));
      await tester.pumpAndSettle();
      expect(find.text('Kota Bogor'), findsNothing);
      await tester.tap(find.text('Pilih kota / kabupaten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kota Semarang'));
      await tester.pumpAndSettle();
      expect(find.text('Kota Semarang'), findsOneWidget);
    });

    testWidgets('Form: wilayah gagal dimuat, bisa diketik', (tester) async {
      await _show(tester, _Request({}, user: _umkm), const NeedFormPage());
      final field = find.ancestor(
        of: find.text('Contoh: Jawa Barat'),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).readOnly, isFalse);
      await tester.enterText(field, 'Bali');
      expect(find.text('Bali'), findsOneWidget);
    });
  });

  group('Katalog', () {
    final Routes detail = {'/catalog/api/products/3/': (_) => _product};

    testWidgets('UMKM membuat kampanye dari detail produk', (tester) async {
      final request = _Request({
        ...detail,
        '/catalog/api/products/': (_) => {
          'results': [_product],
        },
      }, user: _umkm);
      await _show(tester, request, const ProductDetailPage(productId: 3));
      expect(find.text('Hapus Produk (Admin)'), findsNothing);
      await tester.tap(find.text('Buat Kampanye Baru'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupbuyFormPage), findsOneWidget);
      expect(find.textContaining('Besek Bambu ·'), findsOneWidget);
    });

    testWidgets('Admin bisa menghapus produk, tidak bisa mengubah', (
      tester,
    ) async {
      final request = _Request({
        ...detail,
        '/catalog/api/products/3/delete/': (_) => {'deleted': 3},
      }, user: _admin);
      await _show(tester, request, const ProductDetailPage(productId: 3));
      expect(find.text('Ubah'), findsNothing);
      expect(find.text('Buat Kampanye Baru'), findsNothing);
      await tester.tap(find.text('Hapus Produk (Admin)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('kampanye patungannya'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Produk'));
      await tester.pumpAndSettle();
      expect(request.posted, ['/catalog/api/products/3/delete/']);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Form: material wajib dipilih dari daftar server, deskripsi '
        'boleh kosong, harga desimal diterima', (tester) async {
      Map<String, dynamic>? sent;
      final request = _Request({
        '/mock-api/materials/': (_) => {
          'results': [
            {'id': 77, 'name': 'Daun Pisang'},
          ],
        },
        '/catalog/api/products/create/': (body) {
          sent = body;
          return {'id': 5, ...?body};
        },
      }, user: _supplier);
      await _show(tester, request, const ProductFormPage());
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Bungkus daun');
      await tester.enterText(fields.at(1), '0');
      await tester.enterText(fields.at(2), '10');
      final save = find.widgetWithText(FilledButton, 'Simpan Produk');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(sent, isNull);

      await tester.tap(find.byKey(const ValueKey('material-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daun Pisang'));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(1), '1200,5');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(sent?['material_id'], 77);
      expect(sent?['price'], 1200.5);
      expect(sent?['description'], '');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Form edit mempertahankan harga desimal', (tester) async {
      await _show(
        tester,
        _Request({}, user: _supplier),
        ProductFormPage(product: Product.fromJson(_product)),
      );
      expect(find.text('1200.5'), findsOneWidget);
    });

    testWidgets('Filter food grade dikirim ke server', (tester) async {
      final request = _Request({
        '/catalog/api/products/': (_) => {'results': []},
      });
      await _show(tester, request, const CatalogPage());
      await tester.tap(find.text('Food grade'));
      await tester.pumpAndSettle();
      expect(request.fetched.last, '/catalog/api/products/?food_grade=true');
      await tester.tap(find.text('Food grade'));
      await tester.pumpAndSettle();
      expect(request.fetched.last, '/catalog/api/products/');
    });

    testWidgets('Supplier tanpa profil lengkap diarahkan ke form profil', (
      tester,
    ) async {
      for (final profile in [
        {'error': 'Profil supplier belum dibuat.'},
        _supplierJson(9, 'Eco', false),
        _supplierJson(9, 'Eco', true),
      ]) {
        final request = _Request({
          '/catalog/api/products/': (_) => {'results': []},
          '/suppliers/api/profile/': (_) => profile,
        }, user: _supplier);
        await _show(tester, request, const CatalogPage());
        await tester.tap(find.text('Tambah Produk'));
        await tester.pumpAndSettle();
        final complete = profile['is_verified'] == true;
        expect(
          find.byType(complete ? ProductFormPage : SupplierProfilePage),
          findsOneWidget,
          reason: '$profile',
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
