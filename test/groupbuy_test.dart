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

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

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
    usePhoneScreen(tester);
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

    expect(find.text('Ubah Komitmen'), findsOneWidget);
    expect(
      find.text('Batalkan Kampanye'),
      findsNothing,
      reason: 'bukan pembuat',
    );
    // Label peserta: pembuat kampanye dan akun yang sedang login.
    expect(find.textContaining('umkm1 · Pembuat'), findsOneWidget);
    expect(find.textContaining('umkm2 · Anda'), findsOneWidget);

    await tester.tap(find.text('Batalkan komitmen saya (100 pcs)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan komitmen'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/groupbuy/api/commitments/22/cancel/']);
    expect(find.widgetWithText(FilledButton, 'Gabung'), findsOneWidget);
    expect(find.text('Komitmen dibatalkan.'), findsOneWidget);
  });

  testWidgets('Pesan error dari server ditampilkan saat gabung ditolak', (
    tester,
  ) async {
    usePhoneScreen(tester);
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

    await tester.enterText(find.byType(TextField), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'Gabung'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/groupbuy/api/campaigns/1/join/']);
    expect(find.text('Kampanye ini sudah ditutup.'), findsOneWidget);
  });

  testWidgets('Pembuat melihat tombol ubah dan batalkan kampanye', (
    tester,
  ) async {
    usePhoneScreen(tester);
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

    expect(find.text('Ubah Kampanye'), findsOneWidget);
    expect(find.text('Batalkan Kampanye'), findsOneWidget);
  });

  testWidgets('Tamu tidak melihat tombol aksi', (tester) async {
    usePhoneScreen(tester);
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
    expect(find.textContaining('Login dulu'), findsOneWidget);
  });

  testWidgets('Filter status memuat ulang daftar dengan query status', (
    tester,
  ) async {
    usePhoneScreen(tester);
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
    expect(find.text('Buat Kampanye'), findsOneWidget, reason: 'akun UMKM');

    await tester.tap(find.widgetWithText(GroupbuyChip, 'Terbuka'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(request.fetched, contains('/groupbuy/api/campaigns/?status=OPEN'));

    // "Kampanye saya" ada di sheet filter.
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('switch-Kampanye saya')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Tampilkan'));
    await tester.pumpAndSettle();
    expect(
      request.fetched,
      contains('/groupbuy/api/campaigns/?status=OPEN&mine=1'),
    );
  });

  testWidgets('Bottom sheet filter mengirim material dan food grade', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final request = FakeRequest({
      '/auth/api/me/': (_) => umkm2,
      '/groupbuy/api/campaigns/': (_) => {'results': []},
    });

    await tester.pumpWidget(wrap(request, const GroupbuyPage()));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada kampanye yang cocok'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(GroupbuyChip, 'Anyaman Pandan'));
    await tester.tap(find.byKey(const ValueKey('switch-Food grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tampilkan 0 kampanye'));
    await tester.pumpAndSettle();

    expect(
      request.fetched.last,
      '/groupbuy/api/campaigns/?material=6&food_grade=1',
    );

    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(request.fetched.last, '/groupbuy/api/campaigns/');
  });

  testWidgets('Progress bar bergeser halus saat jumlah berubah', (
    tester,
  ) async {
    Widget progress(List<Map<String, dynamic>> participants) => MaterialApp(
      home: Scaffold(
        body: CampaignProgress(
          campaign: Campaign.fromJson(detailJson(participants: participants)),
        ),
      ),
    );
    double width() => tester
        .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .widthFactor!;

    await tester.pumpWidget(progress([creatorCommitment]));
    expect(width(), 0.4, reason: 'tampil pertama tanpa animasi');

    await tester.pumpWidget(progress([creatorCommitment, myCommitment]));
    await tester.pump(const Duration(milliseconds: 140));
    expect(width(), inExclusiveRange(0.4, 0.6));
    await tester.pumpAndSettle();
    expect(width(), 0.6);
  });

  testWidgets('Toast hilang setelah ditutup atau lewat 4 detik', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showMessage(context, 'Halo'),
            child: const Text('tampilkan'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('tampilkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Halo'), findsNothing);

    await tester.tap(find.text('tampilkan'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Halo'), findsNothing);
  });

  testWidgets(
    'Pembuat tidak bisa hapus atau ubah batas waktu setelah ada peserta lain',
    (tester) async {
      usePhoneScreen(tester);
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

      expect(find.text('Ubah Komitmen'), findsOneWidget);
      expect(find.text('Batalkan Kampanye'), findsNothing);
      expect(find.text('Ubah Kampanye'), findsNothing);
      expect(find.textContaining('Batalkan komitmen'), findsNothing);
      expect(find.textContaining('Sudah ada UMKM lain'), findsOneWidget);
    },
  );

  testWidgets('Tombol Buat Kampanye muncul tanpa animasi', (tester) async {
    usePhoneScreen(tester);
    final request = FakeRequest({
      '/auth/api/me/': (_) => umkm2,
      '/groupbuy/api/campaigns/': (_) => {'results': []},
    });

    await tester.pumpWidget(wrap(request, const GroupbuyPage()));
    final button = find.widgetWithText(FilledButton, 'Buat Kampanye');
    for (var i = 0; i < 5 && button.evaluate().isEmpty; i++) {
      await tester.pump();
    }
    final first = tester.getRect(button);
    await tester.pumpAndSettle();

    expect(first, tester.getRect(button));
  });
}
