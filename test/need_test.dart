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
      expect(
        need.description,
        'Box pengiriman berbahan karton bergelombang ramah lingkungan.',
      );
      expect(need.status, 'OPEN');
      expect(need.author, 'supplier_eco');
      expect(need.isFulfilled, isFalse);
      expect(need.statusLabel, 'Terbuka');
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
      expect(find.text('Target: 1.500 pcs'), findsOneWidget);
      expect(find.textContaining('Semarang'), findsOneWidget);
      expect(find.text('Terbuka'), findsOneWidget);
      expect(find.textContaining('supplier_eco'), findsOneWidget);

      await tester.tap(find.text('Lihat Detail'));
      expect(tapped, isTrue);
    });

    testWidgets(
      'Semua halaman kebutuhan tidak overflow di layar 320x640 dengan textScaler 1.3',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final longNeed = Need.fromJson({
          ...sampleNeedJson,
          'title':
              'Butuh Paper Bag Food Grade Tahan Minyak Ukuran Besar untuk Katering Harian',
          'packaging_type': 'Paper Bag Food Grade Laminasi Alami',
          'city': 'Kabupaten Bandung Barat',
          'province': 'Daerah Istimewa Yogyakarta',
          'author': 'umkm_katering_nusantara_jaya',
        });

        Widget wrapSmall(Widget child) => MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(home: child),
            );

        final request = CookieRequest()
          ..loggedIn = true
          ..jsonData = {'username': 'umkm_katering_nusantara_jaya'};

        await tester.pumpWidget(
          Provider<CookieRequest>.value(
            value: request,
            child: wrapSmall(const NeedsPage()),
          ),
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrapSmall(
            Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: NeedCard(need: longNeed, onTap: () {}),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(longNeed.title), findsOneWidget);

        await tester.pumpWidget(
          Provider<CookieRequest>.value(
            value: request,
            child: wrapSmall(
              NeedDetailPage(
                needId: longNeed.id,
                initialNeed: longNeed,
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(longNeed.title), findsOneWidget);
        expect(find.textContaining('Kabupaten Bandung Barat'), findsOneWidget);

        await tester.pumpWidget(
          Provider<CookieRequest>.value(
            value: request,
            child: wrapSmall(const NeedFormPage()),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'NeedsPage menampilkan header dan tombol Login untuk Posting saat belum login',
      (tester) async {
        await tester.pumpWidget(
          Provider(
            create: (_) => CookieRequest(),
            child: const MaterialApp(
              home: NeedsPage(),
            ),
          ),
        );

        expect(find.text('Papan Kebutuhan'), findsOneWidget);
        expect(
          find.text('Cari kemasan yang belum ada di katalog?'),
          findsOneWidget,
        );
        expect(find.text('Login untuk Posting'), findsOneWidget);
        expect(find.text('Posting Kebutuhan'), findsNothing);
      },
    );

    testWidgets(
      'NeedsPage menampilkan FAB Posting Kebutuhan saat sudah login',
      (tester) async {
        final request = CookieRequest()
          ..loggedIn = true
          ..jsonData = {'username': 'umkm_kue'};

        await tester.pumpWidget(
          Provider<CookieRequest>.value(
            value: request,
            child: const MaterialApp(
              home: NeedsPage(),
            ),
          ),
        );

        expect(find.text('Posting Kebutuhan'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
      },
    );

    testWidgets(
      'NeedsPage menyembunyikan FAB Posting Kebutuhan untuk akun Supplier',
      (tester) async {
        final request = CookieRequest()
          ..loggedIn = true
          ..jsonData = {'username': 'supplier_eco', 'role': 'SUPPLIER'};

        await tester.pumpWidget(
          Provider<CookieRequest>.value(
            value: request,
            child: const MaterialApp(
              home: NeedsPage(),
            ),
          ),
        );

        expect(find.text('Posting Kebutuhan'), findsNothing);
        expect(find.byType(FloatingActionButton), findsNothing);
      },
    );

    testWidgets('NeedDetailPage menampilkan detail informasi kebutuhan',
        (tester) async {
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

      expect(find.text('Papan Kebutuhan'), findsOneWidget);
      expect(find.text('Box Karton Bergelombang untuk Tempe'), findsOneWidget);
      expect(find.text('1.500 pcs'), findsOneWidget);
      expect(find.textContaining('Semarang, Jawa Tengah'), findsOneWidget);
      expect(find.text('Karton Bergelombang'), findsOneWidget);
      expect(find.text('Deskripsi Kebutuhan'), findsOneWidget);
    });

    testWidgets('NeedFormPage menampilkan form input dengan benar',
        (tester) async {
      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: const MaterialApp(
            home: NeedFormPage(),
          ),
        ),
      );

      expect(find.text('Papan Kebutuhan'), findsOneWidget);
      expect(find.text('Posting Kebutuhan'), findsOneWidget);
      expect(find.text('Judul Kebutuhan *'), findsOneWidget);
      expect(find.text('Jenis Kemasan *'), findsOneWidget);
      expect(find.text('Estimasi Jumlah (pcs) *'), findsOneWidget);
      expect(find.text('Provinsi *'), findsOneWidget);
      expect(find.text('Kota / Kabupaten *'), findsOneWidget);
      expect(find.text('Simpan Kebutuhan'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    });

    testWidgets('Tombol menu di header membuka panel menu, logo tidak bisa diklik',
        (tester) async {
      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: const MaterialApp(
            home: NeedsPage(),
          ),
        ),
      );

      await tester.tap(find.text('WRAP UP!'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsNothing);

      await tester.tap(find.byKey(const Key('wrapup-menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
    });
  });
}
