import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/review.dart';
import 'package:wrapup_mobile/screens/reviews_page.dart';

void main() {
  final sampleReviewJson = {
    'id': 7,
    'supplier_id': 2,
    'supplier_name': 'CV Mendong Jaya',
    'reviewer_id': 11,
    'reviewer': 'umkm_katering',
    'rating': 5,
    'comment': 'Besek mendong rapi, kokoh, dan ramah lingkungan.',
    'created_at': '2026-11-25T10:30:00+07:00',
  };

  group('Review & SupplierOption Model Tests', () {
    test('Review.fromJson membaca response API reviews dengan tepat', () {
      final review = Review.fromJson(sampleReviewJson);

      expect(review.id, 7);
      expect(review.supplierId, 2);
      expect(review.supplierName, 'CV Mendong Jaya');
      expect(review.reviewerId, 11);
      expect(review.reviewerName, 'umkm_katering');
      expect(review.rating, 5);
      expect(review.comment, 'Besek mendong rapi, kokoh, dan ramah lingkungan.');
      expect(review.formattedDate, contains('2026'));
    });

    test('Review.isOwnedBy mendeteksi pemilik berdasarkan id atau username', () {
      final review = Review.fromJson(sampleReviewJson);

      expect(review.isOwnedBy({'id': 11, 'username': 'umkm_katering'}), isTrue);
      expect(review.isOwnedBy({'id': 99, 'username': 'umkm_lain'}), isFalse);
      expect(review.isOwnedBy({'username': 'umkm_katering'}), isTrue);
      expect(review.isOwnedBy({}), isFalse);
    });

    test('Review.toJson dan SupplierOption.fromJson bekerja dengan benar', () {
      final review = Review.fromJson(sampleReviewJson);
      final json = review.toJson();
      expect(json['id'], 7);
      expect(json['supplier_id'], 2);
      expect(json['rating'], 5);

      final supplier = SupplierOption.fromJson({
        'id': 2,
        'business_name': 'CV Mendong Jaya',
      });
      expect(supplier.id, 2);
      expect(supplier.businessName, 'CV Mendong Jaya');
    });
  });

  group('Review Widgets Tests', () {
    testWidgets('ReviewCard menampilkan data ulasan dan menyembunyikan menu bagi bukan pemilik',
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

      expect(find.text('umkm_katering'), findsOneWidget);
      expect(find.text('Pemasok: CV Mendong Jaya'), findsOneWidget);
      expect(find.text('Besek mendong rapi, kokoh, dan ramah lingkungan.'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsNothing);
    });

    testWidgets('ReviewCard menampilkan aksi Ubah & Hapus bagi pemilik ulasan', (tester) async {
      final review = Review.fromJson(sampleReviewJson);
      bool edited = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewCard(
              review: review,
              isMine: true,
              onEdit: () => edited = true,
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('umkm_katering (Anda)'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Ubah'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
      expect(edited, isTrue);
    });

    testWidgets('ReviewsPage menampilkan AppBar dan tombol Tulis Ulasan', (tester) async {
      await tester.pumpWidget(
        Provider(
          create: (_) => CookieRequest(),
          child: const MaterialApp(
            home: ReviewsPage(),
          ),
        ),
      );

      expect(find.text('Review & Rating'), findsOneWidget);
      expect(find.text('Tulis Ulasan'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('ReviewsPage refresh tidak melempar error Future pada setState', (tester) async {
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

      expect(find.text('Besek mendong rapi, kokoh, dan ramah lingkungan.'), findsOneWidget);

      // Ubah data lalu picu _refresh() lewat submit pencarian
      fakeRequest.reviewsPayload = {
        'results': [
          {
            ...sampleReviewJson,
            'id': 8,
            'comment': 'Ulasan baru setelah refresh berhasil tampil!',
          },
        ],
      };

      await tester.enterText(find.byType(TextField), 'baru');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Ulasan baru setelah refresh berhasil tampil!'), findsOneWidget);
    });
  });
}

class _FakeCookieRequest extends CookieRequest {
  Map<String, dynamic> reviewsPayload;

  _FakeCookieRequest({required this.reviewsPayload});

  @override
  Future<dynamic> get(String url) async {
    if (url.contains('/suppliers/api/')) {
      return {
        'results': [
          {'id': 2, 'business_name': 'CV Mendong Jaya'},
        ],
      };
    }
    return reviewsPayload;
  }
}
