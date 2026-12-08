import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/need.dart';
import 'package:wrapup_mobile/screens/need_detail_page.dart';
import 'package:wrapup_mobile/screens/need_form_page.dart';
import 'package:wrapup_mobile/screens/needs_page.dart';

void main() {
  final sampleNeedJson = {
    'id': 10,
    'title': 'Box Karton Bergelombang untuk Tempe',
    'packaging_type': 'Karton Bergelombang',
    'quantity': 1500,
    'province': 'Jawa Tengah',
    'city': 'Semarang',
    'description': 'Box pengiriman berbahan karton bergelombang ramah lingkungan.',
    'status': 'OPEN',
    'author': 'supplier_eco',
    'created_at': '2026-10-06T15:00:00+07:00',
  };

  group('Need Model Tests', () {
    test('Need.fromJson membaca response API needs dengan tepat', () {
      final need = Need.fromJson(sampleNeedJson);

      expect(need.id, 10);
      expect(need.title, 'Box Karton Bergelombang untuk Tempe');
      expect(need.packagingType, 'Karton Bergelombang');
      expect(need.quantity, 1500);
      expect(need.province, 'Jawa Tengah');
      expect(need.city, 'Semarang');
      expect(need.description, 'Box pengiriman berbahan karton bergelombang ramah lingkungan.');
      expect(need.status, 'OPEN');
      expect(need.author, 'supplier_eco');
      expect(need.isFulfilled, isFalse);
      expect(need.statusLabel, 'Mencari Supplier');
      expect(need.formattedDate, contains('2026'));
    });

    test('Need statusLabel berubah sesuai status FULFILLED', () {
      final json = Map<String, dynamic>.from(sampleNeedJson);
      json['status'] = 'FULFILLED';
      final need = Need.fromJson(json);

      expect(need.isFulfilled, isTrue);
      expect(need.statusLabel, 'Terpenuhi');
    });

    test('Need.toJson mengembalikan map yang sesuai', () {
      final need = Need.fromJson(sampleNeedJson);
      final json = need.toJson();

      expect(json['id'], 10);
      expect(json['title'], need.title);
      expect(json['packaging_type'], need.packagingType);
      expect(json['quantity'], need.quantity);
      expect(json['status'], need.status);
    });
  });

  group('Need Widgets Tests', () {
    testWidgets('NeedCard menampilkan informasi kebutuhan', (tester) async {
      final need = Need.fromJson(sampleNeedJson);
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NeedCard(
              need: need,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Box Karton Bergelombang untuk Tempe'), findsOneWidget);
      expect(find.text('Karton Bergelombang'), findsOneWidget);
      expect(find.text('Target: 1500 pcs'), findsOneWidget);
      expect(find.textContaining('Semarang'), findsOneWidget);
      expect(find.text('Mencari Supplier'), findsOneWidget);
      expect(find.textContaining('supplier_eco'), findsOneWidget);

      await tester.tap(find.text('Lihat Detail'));
      expect(tapped, isTrue);
    });

    testWidgets('NeedCard dan NeedDetailPage tidak overflow di layar kecil (320px)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final longNeed = Need.fromJson({
        ...sampleNeedJson,
        'title': 'Butuh Paper Bag Food Grade Tahan Minyak Ukuran Besar untuk Katering Harian',
        'packaging_type': 'Paper Bag Food Grade Laminasi Alami',
        'city': 'Kabupaten Bandung Barat',
        'province': 'Daerah Istimewa Yogyakarta',
        'author': 'umkm_katering_nusantara_jaya',
      });

      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: NeedCard(need: longNeed, onTap: () {}),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(longNeed.title), findsOneWidget);

      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: MaterialApp(
            home: NeedDetailPage(
              needId: longNeed.id,
              initialNeed: longNeed,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(longNeed.title), findsOneWidget);
      expect(find.textContaining('Kabupaten Bandung Barat'), findsOneWidget);
    });

    testWidgets('NeedsPage menampilkan AppBar dan FloatingActionButton', (tester) async {
      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: const MaterialApp(
            home: NeedsPage(),
          ),
        ),
      );

      expect(find.text('Papan Kebutuhan'), findsNWidgets(2));
      expect(find.text('Cari kemasan yang belum ada di katalog?'), findsOneWidget);
      expect(find.text('Buat Kebutuhan'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('NeedDetailPage menampilkan detail informasi kebutuhan', (tester) async {
      final need = Need.fromJson(sampleNeedJson);

      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: MaterialApp(
            home: NeedDetailPage(
              needId: need.id,
              initialNeed: need,
            ),
          ),
        ),
      );

      expect(find.text('Detail Kebutuhan'), findsOneWidget);
      expect(find.text('Box Karton Bergelombang untuk Tempe'), findsOneWidget);
      expect(find.text('1500 pcs'), findsOneWidget);
      expect(find.textContaining('Semarang, Jawa Tengah'), findsOneWidget);
      expect(find.text('Karton Bergelombang'), findsOneWidget);
      expect(find.text('Deskripsi Kebutuhan'), findsOneWidget);
    });

    testWidgets('NeedFormPage menampilkan form input dengan benar', (tester) async {
      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: const MaterialApp(
            home: NeedFormPage(),
          ),
        ),
      );

      expect(find.text('Buat Kebutuhan Baru'), findsOneWidget);
      expect(find.text('Posting Kebutuhan'), findsOneWidget);
      expect(find.text('Judul Kebutuhan *'), findsOneWidget);
      expect(find.text('Jenis Kemasan *'), findsOneWidget);
      expect(find.text('Estimasi Jumlah (pcs) *'), findsOneWidget);
      expect(find.text('Provinsi *'), findsOneWidget);
      expect(find.text('Kota / Kabupaten *'), findsOneWidget);
      expect(find.text('Simpan Kebutuhan'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    });
  });
}
