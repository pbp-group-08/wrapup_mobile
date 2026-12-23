import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/review.dart';
import 'package:wrapup_mobile/screens/reviews_page.dart';

void main() {
  final sampleReviewJson = {
    'id': 7,
    'supplier_id': 1,
    'supplier_name': 'Eco Pack Jaya',
    'reviewer_id': 5,
    'reviewer': 'umkm_kue',
    'rating': 4,
    'comment': 'Box rapi, kuat, dan pengiriman tepat waktu.',
    'created_at': '2026-12-07T10:00:00+07:00',
  };

  group('Review & SupplierOption Model Tests', () {
    test('Review.fromJson membaca response API reviews dengan tepat', () {
      final review = Review.fromJson(sampleReviewJson);

      expect(review.id, 7);
      expect(review.supplierId, 1);
      expect(review.supplierName, 'Eco Pack Jaya');
      expect(review.reviewerId, 5);
      expect(review.reviewerName, 'umkm_kue');
      expect(review.rating, 4);
      expect(review.comment, 'Box rapi, kuat, dan pengiriman tepat waktu.');
      expect(review.formattedDate, contains('2026'));
    });

    test('Review.isOwnedBy mendeteksi pemilik berdasarkan id atau username', () {
      final review = Review.fromJson(sampleReviewJson);

      expect(review.isOwnedBy({'id': 5, 'username': 'umkm_kue'}), isTrue);
      expect(review.isOwnedBy({'id': 99, 'username': 'umkm_lain'}), isFalse);
      expect(review.isOwnedBy({'username': 'umkm_kue'}), isTrue);
      expect(review.isOwnedBy({}), isFalse);
    });

    test('Review.toJson dan SupplierOption.fromJson bekerja dengan benar', () {
      final review = Review.fromJson(sampleReviewJson);
      final json = review.toJson();
      expect(json['id'], 7);
      expect(json['supplier_id'], 1);
      expect(json['rating'], 4);

      final supplier = SupplierOption.fromJson({
        'id': 1,
        'business_name': 'Eco Pack Jaya',
      });
      expect(supplier.id, 1);
      expect(supplier.businessName, 'Eco Pack Jaya');
    });
  });

  group('Review Widgets Tests (Figma UI)', () {
    testWidgets(
        'ReviewCard menampilkan badge UMKM dan menyembunyikan tombol bagi bukan pemilik',
        (tester) async {
      final review = Review.fromJson(sampleReviewJson);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewCard(
              review: review,
              isMine: false,
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('umkm_kue'), findsOneWidget);
      expect(find.text('UMKM'), findsOneWidget);
      expect(find.text('Box rapi, kuat, dan pengiriman tepat waktu.'), findsOneWidget);
      expect(find.text('Edit Ulasan'), findsNothing);
      expect(find.text('Hapus'), findsNothing);
    });

    testWidgets(
        'ReviewCard menampilkan tombol Edit Ulasan & Hapus di bawah kartu bagi pemilik',
        (tester) async {
      final review = Review.fromJson(sampleReviewJson);
      bool edited = false;
      bool deleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewCard(
              review: review,
              isMine: true,
              onEdit: () => edited = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      );

      expect(find.text('umkm_kue'), findsOneWidget);
      expect(find.text('UMKM'), findsOneWidget);
      expect(find.text('Edit Ulasan'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Edit Ulasan'));
      expect(edited, isTrue);

      await tester.tap(find.text('Hapus'));
      expect(deleted, isTrue);
    });

    testWidgets('ReviewsPage sebelum login menampilkan banner info & tombol Login Sekarang',
        (tester) async {
      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(initialSupplierId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('WRAP UP!'), findsOneWidget);
      expect(find.text('Ulasan & Rating'), findsOneWidget);
      expect(find.text('4.0'), findsOneWidget);
      expect(
        find.text('Hanya UMKM yang sudah login yang dapat menulis ulasan.'),
        findsOneWidget,
      );
      expect(find.text('Login Sekarang'), findsOneWidget);
      expect(find.text('Ulasan Pelanggan (1)'), findsOneWidget);
    });

    testWidgets(
        'ReviewsPage setelah login & sudah mengulas menampilkan banner lime + tombol Edit/Hapus',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
        loggedInUser: {'id': 5, 'username': 'umkm_kue', 'role': 'UMKM'},
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(initialSupplierId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Anda sudah memberi ulasan untuk supplier ini. Edit atau hapus di bawah.',
        ),
        findsOneWidget,
      );
      expect(find.text('Edit Ulasan'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
    });

    testWidgets('ReviewsPage refresh tidak melempar error Future pada setState',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Box rapi, kuat, dan pengiriman tepat waktu.'), findsOneWidget);

      fakeRequest.reviewsPayload = {
        'results': [
          {
            ...sampleReviewJson,
            'id': 8,
            'comment': 'Ulasan baru setelah refresh berhasil tampil!',
          },
        ],
      };

      await tester.tap(find.byKey(const ValueKey('toggle_search_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'baru');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Ulasan baru setelah refresh berhasil tampil!'), findsOneWidget);
    });

    testWidgets(
        'Header menyembunyikan username di layar sempit (< 360px) + huruf besar tanpa overflow',
        (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {'results': []},
        loggedInUser: {
          'id': 5,
          'username': 'umkm_kemasan_panjang_sekali',
          'role': 'UMKM',
        },
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.5),
              ),
              child: child!,
            ),
            home: const ReviewsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('umkm_kemasan_panjang_sekali'), findsNothing);
      expect(find.byType(CircleAvatar), findsOneWidget);

      // Ketuk logo tidak membuka menu, ketuk tombol burger kiri atas membuka menu panel
      await tester.tap(find.text('WRAP UP!'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsNothing);

      await tester.tap(find.byKey(const Key('wrapup-menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
    });

    testWidgets(
        'Hapus ulasan memakai showConfirmSheet dan pemilih supplier memakai showPickerSheet',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
        loggedInUser: {'id': 5, 'username': 'umkm_kue', 'role': 'UMKM'},
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka showPickerSheet pemilih supplier dari header
      await tester.tap(find.byKey(const ValueKey('supplier_picker_button')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih supplier'), findsOneWidget);
      await tester.tap(find.text('Eco Pack Jaya').last);
      await tester.pumpAndSettle();

      // Buka showConfirmSheet hapus ulasan (bukan AlertDialog bawaan)
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus ulasan ini?'), findsOneWidget);
      expect(find.text('Hapus Ulasan'), findsOneWidget);
      expect(find.text('Tidak jadi'), findsOneWidget);
    });

    testWidgets(
        'Akun SUPPLIER tidak melihat tombol Tulis Ulasan maupun chip Ulasan Saya',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
        loggedInUser: {'id': 2, 'username': 'supplier_eco', 'role': 'SUPPLIER'},
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tulis Ulasan'), findsNothing);
      expect(find.text('Ulasan Saya'), findsNothing);
      expect(
        find.text('Hanya akun UMKM yang dapat menulis ulasan supplier.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Status sudah mengulas (hasReviewed) tetap terjaga walau hasil pencarian q kosong',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
        loggedInUser: {'id': 5, 'username': 'umkm_kue', 'role': 'UMKM'},
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(initialSupplierId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Anda sudah memberi ulasan untuk supplier ini. Edit atau hapus di bawah.',
        ),
        findsOneWidget,
      );

      // Saat mencari kata kunci yang hasilnya kosong, tombol Tulis Ulasan tidak boleh muncul lagi
      fakeRequest.reviewsPayload = {'results': []};
      await tester.tap(find.byKey(const ValueKey('toggle_search_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'tidak_ada_hasil');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Anda sudah memberi ulasan untuk supplier ini. Edit atau hapus di bawah.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tulis Ulasan'), findsNothing);
    });

    testWidgets(
        'Akun Admin melihat tombol Hapus pada ulasan orang lain tanpa tombol Edit',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [sampleReviewJson],
        },
        loggedInUser: {
          'id': 99,
          'username': 'admin_wrapup',
          'role': 'ADMIN',
          'is_admin': true,
        },
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Ulasan'), findsNothing);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ulasan dari umkm_kue akan dihapus.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Rata-rata rating tetap dari semua ulasan saat pencarian aktif dan tampil tombol Reset Filter',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRequest = _FakeCookieRequest(
        reviewsPayload: {
          'results': [
            sampleReviewJson, // rating 4
            {
              ...sampleReviewJson,
              'id': 8,
              'reviewer_id': 9,
              'reviewer': 'umkm_lain',
              'rating': 2,
              'comment': 'Agak lambat.',
            },
          ],
        },
      );

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: fakeRequest,
          child: const MaterialApp(
            home: ReviewsPage(initialSupplierId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Rata-rata awal (4 + 2) / 2 = 3.0
      expect(find.text('3.0'), findsOneWidget);
      expect(find.text('2 ulasan UMKM'), findsOneWidget);

      // Cari kata yang tidak ada -> daftar kosong + tombol Reset Filter, tapi skor tetap 3.0!
      fakeRequest.filteredPayload = {'results': []};
      await tester.tap(find.byKey(const ValueKey('toggle_search_button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'tidak_ada');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('3.0'), findsOneWidget);
      expect(find.text('2 ulasan UMKM'), findsOneWidget);
      expect(find.text('Reset Filter'), findsOneWidget);
    });
  });
}

class _FakeCookieRequest extends CookieRequest {
  Map<String, dynamic> reviewsPayload;
  Map<String, dynamic>? filteredPayload;

  _FakeCookieRequest({
    required this.reviewsPayload,
    Map<String, dynamic>? loggedInUser,
  }) {
    if (loggedInUser != null) {
      loggedIn = true;
      jsonData = loggedInUser;
    }
  }

  @override
  Future<dynamic> get(String url) async {
    if (url.contains('/suppliers/api/')) {
      return {
        'results': [
          {'id': 1, 'business_name': 'Eco Pack Jaya'},
        ],
      };
    }
    if ((url.contains('q=') || url.contains('mine=1')) &&
        filteredPayload != null) {
      return filteredPayload;
    }
    return reviewsPayload;
  }
}
