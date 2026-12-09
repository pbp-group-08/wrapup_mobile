
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/product.dart';
import 'package:wrapup_mobile/screens/catalog_page.dart';
import 'package:wrapup_mobile/screens/product_detail_page.dart';
import 'package:wrapup_mobile/screens/product_form_page.dart';

class FakeCatalogRequest extends CookieRequest {
  final Map<String, dynamic Function(Map<String, dynamic>? body)> routes;
  final List<String> postedPaths = [];
  final List<Map<String, dynamic>> postedBodies = [];

  FakeCatalogRequest(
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
    if (handler == null) return {'error': 'Not found'};
    return handler(body);
  }

  @override
  Future<dynamic> get(String url) async => _reply(url, null);

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    final decoded = jsonDecode(data as String) as Map<String, dynamic>;
    postedPaths.add(path);
    postedBodies.add(decoded);
    return _reply(url, decoded);
  }
}

Widget _wrapCatalog(CookieRequest request, Widget child) =>
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(home: child),
    );

void main() {
  group('Product Model Tests', () {
    final sampleProductJson = {
      'id': 1,
      'supplier': 10,
      'supplier_name': 'Supplier A',
      'name': 'Paper Bowl',
      'material_id': 3,
      'material_name': 'Kertas Kraft Daur Ulang',
      'price': 2500,
      'min_order': 100,
      'description': 'Kemasan ramah lingkungan',
    };

    test('Product.fromJson parses product correctly', () {
      final product = Product.fromJson(sampleProductJson);

      expect(product.id, 1);
      expect(product.supplier, 10);
      expect(product.supplierName, 'Supplier A');
      expect(product.name, 'Paper Bowl');
      expect(product.materialId, 3);
      expect(product.materialName, 'Kertas Kraft Daur Ulang');
      expect(product.price, 2500.0);
      expect(product.minOrder, 100);
      expect(product.description, 'Kemasan ramah lingkungan');
    });

    test('Product.fromJson handles string numeric values', () {
      final product = Product.fromJson({
        'id': 1,
        'supplier': 10,
        'price': '12500.50',
        'min_order': '50',
      });

      expect(product.price, 12500.50);
      expect(product.minOrder, 50);
    });

    test('Product.fromJson uses default values for missing fields', () {
      final product = Product.fromJson({});

      expect(product.id, 0);
      expect(product.supplier, 0);
      expect(product.supplierName, 'Supplier');
      expect(product.name, '');
      expect(product.materialId, 0);
      expect(product.materialName, '');
      expect(product.price, 0.0);
      expect(product.minOrder, 1);
      expect(product.description, '');
    });

    test('Product.toJson converts product correctly', () {
      final product = Product.fromJson(sampleProductJson);
      final json = product.toJson();

      expect(json['id'], 1);
      expect(json['supplier'], 10);
      expect(json['name'], 'Paper Bowl');
      expect(json['price'], 2500.0);
      expect(json['min_order'], 100);
    });

    test('Product.formattedPrice formats price using Indonesian separator', () {
      final product = Product.fromJson({
        'price': 2500000,
      });

      expect(product.formattedPrice, 'Rp2.500.000');
    });

    test('Product.formattedPrice handles zero', () {
      final product = Product.fromJson({
        'price': 0,
      });

      expect(product.formattedPrice, 'Rp0');
    });
  });

  group('MaterialOption Tests', () {
    test('MaterialOption defaults contains 10 materials', () {
      expect(MaterialOption.defaults.length, 10);
    });

    test('MaterialOption defaults starts with Besek Bambu', () {
      expect(MaterialOption.defaults.first.id, 1);
      expect(MaterialOption.defaults.first.name, 'Besek Bambu');
    });

    test('MaterialOption IDs are unique', () {
      final ids = MaterialOption.defaults.map((e) => e.id).toSet();

      expect(ids.length, MaterialOption.defaults.length);
    });

    test('MaterialOption names are not empty', () {
      for (final material in MaterialOption.defaults) {
        expect(material.name.isNotEmpty, isTrue);
      }
    });
  });

  group('Catalog Widget Tests', () {
    final ownedProduct = {
      'id': 1,
      'supplier': 10,
      'supplier_name': 'Eco Pack Jaya',
      'name': 'Besek Bambu Premium',
      'material_id': 1,
      'material_name': 'Besek Bambu',
      'price': 1200,
      'min_order': 100,
      'description': 'Besek bambu food grade',
    };

    final otherProduct = {
      'id': 2,
      'supplier': 20,
      'supplier_name': 'Bambu Nusantara',
      'name': 'Sedotan Bambu Eco',
      'material_id': 2,
      'material_name': 'Sedotan Bambu',
      'price': 700,
      'min_order': 200,
      'description': 'Sedotan bambu alami',
    };

    testWidgets('CatalogPage memuat produk, memberi padding bawah FAB, dan menampilkan tombol hanya untuk Supplier', (tester) async {
      final supplierReq = FakeCatalogRequest(
        {
          '/catalog/api/products/': (_) => {
                'results': [ownedProduct, otherProduct],
              },
          '/suppliers/api/profile/': (_) => {'id': 10, 'business_name': 'Eco Pack Jaya'},
        },
        isLoggedIn: true,
        userData: {'id': 5, 'username': 'ecopack', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(_wrapCatalog(supplierReq, const CatalogPage()));
      await tester.pumpAndSettle();

      expect(find.text('Besek Bambu Premium'), findsOneWidget);
      expect(find.text('Tambah Produk'), findsOneWidget);
      expect(find.text('Produk Anda'), findsOneWidget);
      expect(find.byIcon(Icons.verified_user), findsWidgets);
      expect(find.byKey(const Key('wrapup-menu-button')), findsOneWidget);
      expect(find.text('Patungan'), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, -420));
      await tester.pumpAndSettle();
      expect(find.text('Sedotan Bambu Eco'), findsOneWidget);

      final list = tester.widget<ListView>(find.byType(ListView));
      expect((list.padding as EdgeInsets).bottom, greaterThanOrEqualTo(80));

      await tester.tap(find.byKey(const Key('wrapup-menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
    });

    testWidgets('CatalogPage aman tanpa overflow di layar kecil (360x640) dengan teks panjang', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final longProduct = {
        'id': 9,
        'supplier': 10,
        'supplier_name': 'CV Kemasan Ramah Lingkungan Nusantara Sejahtera',
        'name': 'Piring Bagasse Ampas Tebu Premium Tahan Panas Ukuran Besar',
        'material_id': 9,
        'material_name': 'Piring Bagasse (Ampas Tebu)',
        'price': 12500,
        'min_order': 1000,
        'description': 'Kemasan biodegradable food grade yang aman untuk makanan panas maupun dingin.',
      };

      final req = FakeCatalogRequest(
        {
          '/catalog/api/products/': (_) => {'results': [longProduct]},
          '/suppliers/api/profile/': (_) => {'id': 10},
        },
        isLoggedIn: true,
        userData: {'id': 5, 'username': 'ecopack_panjang', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(_wrapCatalog(req, const CatalogPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Piring Bagasse Ampas Tebu'), findsOneWidget);
      expect(find.text('Piring Bagasse (Ampas Tebu)'), findsWidgets);
      expect(find.text('Rp12.500 / pcs'), findsOneWidget);
      expect(find.text('MOQ 1000'), findsOneWidget);
      expect(find.text('Lihat Detail'), findsOneWidget);
      expect(find.text('Detail & Program Patungan'), findsNothing);

      // Pastikan chip MOQ rata kanan sejajar dengan badge Produk Anda.
      final moqRight = tester.getTopRight(find.text('MOQ 1000')).dx;
      final ownerRight = tester.getTopRight(find.text('Produk Anda')).dx;
      expect((moqRight - ownerRight).abs(), lessThanOrEqualTo(4));
    });

    testWidgets('CatalogPage menyembunyikan tombol Tambah Produk untuk UMKM', (tester) async {
      final umkmReq = FakeCatalogRequest(
        {
          '/catalog/api/products/': (_) => {'results': [ownedProduct]},
        },
        isLoggedIn: true,
        userData: {'id': 7, 'username': 'umkm_kopi', 'role': 'UMKM'},
      );

      await tester.pumpWidget(_wrapCatalog(umkmReq, const CatalogPage()));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Produk'), findsNothing);
      expect(find.text('Patungan'), findsOneWidget);
      expect(find.text('Detail & Program Patungan'), findsOneWidget);
    });

    testWidgets('CatalogPage header dan navbar aman di 320x640 dengan textScaler 1.3 untuk Supplier', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final supplierReq = FakeCatalogRequest(
        {
          '/catalog/api/products/': (_) => {'results': [ownedProduct]},
          '/suppliers/api/profile/': (_) => {'id': 10},
        },
        isLoggedIn: true,
        userData: {'username': 'supplier_eco', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: supplierReq,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: const CatalogPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Katalog'), findsOneWidget);
      expect(find.text('Supplier'), findsOneWidget);
      expect(find.text('Kebutuhan'), findsOneWidget);
      expect(find.text('Patungan'), findsNothing);

      await tester.tap(find.byKey(const Key('wrapup-menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
    });

    testWidgets('ProductDetailPage menampilkan Ubah & Hapus hanya untuk supplier pemilik dan bisa menghapus produk', (tester) async {
      final ownerReq = FakeCatalogRequest(
        {
          '/catalog/api/products/1/': (_) => ownedProduct,
          '/suppliers/api/profile/': (_) => {'id': 10},
          '/catalog/api/products/1/delete/': (_) => {'deleted': 1},
        },
        isLoggedIn: true,
        userData: {'id': 5, 'username': 'ecopack', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(
        _wrapCatalog(ownerReq, const ProductDetailPage(productId: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ubah Produk'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Produk?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Produk'));
      await tester.pumpAndSettle();

      expect(ownerReq.postedPaths, contains('/catalog/api/products/1/delete/'));
    });

    testWidgets('ProductDetailPage menyembunyikan Ubah, Hapus, dan Patungan untuk supplier lain', (tester) async {
      final otherSupplierReq = FakeCatalogRequest(
        {
          '/catalog/api/products/1/': (_) => ownedProduct,
          '/suppliers/api/profile/': (_) => {'id': 20},
        },
        isLoggedIn: true,
        userData: {'id': 6, 'username': 'bambu', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(
        _wrapCatalog(otherSupplierReq, const ProductDetailPage(productId: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ubah Produk'), findsNothing);
      expect(find.text('Hapus'), findsNothing);
      expect(find.text('Lihat Program Patungan'), findsNothing);
    });

    testWidgets('ProductDetailPage menampilkan Lihat Program Patungan untuk UMKM dan menampilkan error refresh', (tester) async {
      final umkmReq = FakeCatalogRequest(
        {
          '/catalog/api/products/1/': (_) => {'error': 'Produk sudah dihapus.'},
        },
        isLoggedIn: true,
        userData: {'id': 7, 'username': 'umkm_kopi', 'role': 'UMKM'},
      );

      await tester.pumpWidget(
        _wrapCatalog(
          umkmReq,
          ProductDetailPage(
            productId: 1,
            initialProduct: Product.fromJson(ownedProduct),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lihat Program Patungan'), findsOneWidget);
      expect(find.text('Produk sudah dihapus.'), findsOneWidget);
    });

    testWidgets('ProductFormPage mengirim payload create ke endpoint DRF', (tester) async {
      final createReq = FakeCatalogRequest(
        {
          '/catalog/api/products/create/': (body) => {'id': 99, ...?body},
        },
        isLoggedIn: true,
        userData: {'id': 5, 'username': 'ecopack', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(_wrapCatalog(createReq, const ProductFormPage()));
      await tester.enterText(find.byType(TextFormField).at(0), 'Kotak Kraft');
      await tester.tap(find.byKey(const ValueKey('material-field')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Material Kemasan'), findsOneWidget);
      await tester.tap(find.text('Kertas Kraft Daur Ulang'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), '1500');
      await tester.enterText(find.byType(TextFormField).at(2), '100');
      await tester.enterText(find.byType(TextFormField).at(3), 'Kotak kraft ramah lingkungan');
      await tester.drag(find.byType(ListView), const Offset(0, -650));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan Produk'));
      await tester.pumpAndSettle();

      expect(createReq.postedPaths, ['/catalog/api/products/create/']);
      expect(createReq.postedBodies.first['name'], 'Kotak Kraft');
      expect(createReq.postedBodies.first['material_id'], 3);
    });

    testWidgets('ProductFormPage mengirim payload update ke endpoint DRF', (tester) async {
      final editReq = FakeCatalogRequest(
        {
          '/catalog/api/products/1/update/': (body) => {'id': 1, ...?body},
        },
        isLoggedIn: true,
        userData: {'id': 5, 'username': 'ecopack', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(
        _wrapCatalog(
          editReq,
          ProductFormPage(product: Product.fromJson(ownedProduct)),
        ),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'Besek Bambu Baru');
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan Produk'));
      await tester.pumpAndSettle();

      expect(editReq.postedPaths, ['/catalog/api/products/1/update/']);
      expect(editReq.postedBodies.first['name'], 'Besek Bambu Baru');
    });
  });
}
