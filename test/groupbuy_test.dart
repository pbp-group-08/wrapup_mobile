import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/models/campaign.dart';
import 'package:wrapup_mobile/screens/groupbuy_detail_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_widgets.dart';
import 'package:wrapup_mobile/services/groupbuy_api.dart';

/// CookieRequest palsu: membalas berdasarkan path URL, tanpa jaringan.
class FakeRequest extends CookieRequest {
  final Map<String, dynamic Function(Map<String, dynamic>? body)> routes;
  final List<String> posted = [];
  final List<String> fetched = [];

  FakeRequest(this.routes);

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
    return _reply(url, jsonDecode(data as String) as Map<String, dynamic>);
  }
}

Map<String, dynamic> detailJson({
  required List<Map<String, dynamic>> participants,
  String status = 'OPEN',
}) {
  final committed = participants.fold<int>(
    0,
    (sum, p) => sum + (p['qty'] as int),
  );
  return {
    'id': 1,
    'product': 3,
    'product_name': 'Besek Bambu Premium',
    'supplier_name': 'Eco Pack Jaya',
    'target_qty': 500,
    'unit_price': '1200.00',
    'committed_qty': committed,
    'progress_percent': committed * 100 ~/ 500,
    'status': status,
    'deadline': '2026-12-20T10:00:00+07:00',
    'creator': 'umkm1',
    'created_at': '2026-11-20T09:00:00+07:00',
    'participants': participants,
  };
}

const creatorCommitment = {'id': 21, 'username': 'umkm1', 'qty': 200};
const myCommitment = {'id': 22, 'username': 'umkm2', 'qty': 100};
const umkm2 = {'id': 5, 'username': 'umkm2', 'email': '', 'role': 'UMKM'};

Widget wrap(CookieRequest request, Widget child) =>
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(home: child),
    );

void main() {
  group('ApiException.messageOf', () {
    test('membaca {"error"} dan {"errors"} dari wrapup/api.py', () {
      expect(ApiException.messageOf({'error': 'Perlu login.'}), 'Perlu login.');
      expect(
        ApiException.messageOf({
          'errors': {
            'my_qty': ['Harus kurang dari 500 pcs.'],
            'non_field_errors': ['Data tidak valid.'],
          },
        }),
        'Harus kurang dari 500 pcs.\nData tidak valid.',
      );
      expect(ApiException.messageOf({'results': []}), isNull);
      expect(ApiException.messageOf([1, 2]), isNull);
    });
  });

  test('Campaign detail membaca peserta dan komitmen sendiri', () {
    final c = Campaign.fromJson(
      detailJson(participants: [creatorCommitment, myCommitment]),
    );
    expect(c.participants, hasLength(2));
    expect(c.commitmentOf('umkm2')?.id, 22);
    expect(c.commitmentOf('orang_lain'), isNull);
    expect(c.commitmentOf(null), isNull);
    expect(c.remainingQty, 200);
  });

  test('formatRupiah memberi pemisah ribuan', () {
    expect(formatRupiah('1200.00'), 'Rp1.200');
    expect(formatRupiah('1500000'), 'Rp1.500.000');
    expect(formatRupiah('950'), 'Rp950');
  });

  testWidgets('Peserta bisa batal komitmen, lalu tombol kembali jadi Gabung', (
    tester,
  ) async {
    var joined = true;
    final request = FakeRequest({
      '/auth/api/me/': (_) => umkm2,
      '/groupbuy/api/campaigns/1/': (_) => detailJson(
        participants: [creatorCommitment, if (joined) myCommitment],
      ),
      '/groupbuy/api/commitments/22/cancel/': (_) {
        joined = false;
        return detailJson(participants: [creatorCommitment]);
      },
    });

    await tester.pumpWidget(
      wrap(request, const GroupbuyDetailPage(campaignId: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ubah jumlah (100 pcs)'), findsOneWidget);
    expect(find.text('Hapus kampanye'), findsNothing, reason: 'bukan pembuat');
    // Label peserta: pembuat kampanye dan akun yang sedang login.
    final tiles = find.byType(ListTile);
    expect(
      find.descendant(of: tiles, matching: find.text('Pembuat')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tiles, matching: find.text('Anda')),
      findsOneWidget,
    );

    await tester.tap(find.text('Batalkan komitmen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/groupbuy/api/commitments/22/cancel/']);
    expect(find.text('Gabung'), findsOneWidget);
    expect(find.text('Komitmen dibatalkan.'), findsOneWidget);
  });

  testWidgets('Pesan error dari server ditampilkan saat gabung ditolak', (
    tester,
  ) async {
    final request = FakeRequest({
      '/auth/api/me/': (_) => umkm2,
      '/groupbuy/api/campaigns/1/': (_) =>
          detailJson(participants: [creatorCommitment]),
      '/groupbuy/api/campaigns/1/join/': (_) => {
        'error': 'Kampanye ini sudah ditutup.',
      },
    });

    await tester.pumpWidget(
      wrap(request, const GroupbuyDetailPage(campaignId: 1)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gabung'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '50');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/groupbuy/api/campaigns/1/join/']);
    expect(find.text('Kampanye ini sudah ditutup.'), findsOneWidget);
  });

  testWidgets('Pembuat melihat tombol ubah batas waktu dan hapus', (
    tester,
  ) async {
    final request = FakeRequest({
      '/auth/api/me/': (_) => {
        'id': 4,
        'username': 'umkm1',
        'email': '',
        'role': 'UMKM',
      },
      '/groupbuy/api/campaigns/1/': (_) =>
          detailJson(participants: [creatorCommitment]),
    });

    await tester.pumpWidget(
      wrap(request, const GroupbuyDetailPage(campaignId: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ubah batas waktu'), findsOneWidget);
    expect(find.text('Hapus kampanye'), findsOneWidget);
  });

  testWidgets('Tamu tidak melihat tombol aksi', (tester) async {
    final request = FakeRequest({
      '/auth/api/me/': (_) => {'error': 'Perlu login.'},
      '/groupbuy/api/campaigns/1/': (_) =>
          detailJson(participants: [creatorCommitment]),
    });

    await tester.pumpWidget(
      wrap(request, const GroupbuyDetailPage(campaignId: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gabung'), findsNothing);
    expect(find.textContaining('Masuk sebagai UMKM'), findsOneWidget);
  });

  testWidgets('Filter status memuat ulang daftar dengan query status', (
    tester,
  ) async {
    final request = FakeRequest({
      '/auth/api/me/': (_) => umkm2,
      '/groupbuy/api/campaigns/': (_) => {
        'results': [
          detailJson(participants: [creatorCommitment]),
        ],
      },
    });

    await tester.pumpWidget(wrap(request, const GroupbuyPage()));
    await tester.pumpAndSettle();
    expect(find.text('Besek Bambu Premium'), findsOneWidget);
    expect(find.text('Buat kampanye'), findsOneWidget, reason: 'akun UMKM');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Terbuka'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(request.fetched, contains('/groupbuy/api/campaigns/?status=OPEN'));

    await tester.tap(find.widgetWithText(FilterChip, 'Kampanye saya'));
    await tester.pumpAndSettle();
    expect(
      request.fetched,
      contains('/groupbuy/api/campaigns/?status=OPEN&mine=1'),
    );
  });

  testWidgets(
    'Pembuat tidak bisa hapus atau ubah batas waktu setelah ada peserta lain',
    (tester) async {
      final request = FakeRequest({
        '/auth/api/me/': (_) => {
          'id': 4,
          'username': 'umkm1',
          'email': '',
          'role': 'UMKM',
        },
        '/groupbuy/api/campaigns/1/': (_) =>
            detailJson(participants: [creatorCommitment, myCommitment]),
      });

      await tester.pumpWidget(
        wrap(request, const GroupbuyDetailPage(campaignId: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ubah jumlah (200 pcs)'), findsOneWidget);
      expect(find.text('Hapus kampanye'), findsNothing);
      expect(find.text('Ubah batas waktu'), findsNothing);
      expect(find.text('Batalkan komitmen'), findsNothing);
      expect(find.textContaining('Sudah ada UMKM lain'), findsOneWidget);
    },
  );
}
