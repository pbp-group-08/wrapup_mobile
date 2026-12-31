import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:wrapup_mobile/screens/admin_page.dart';
import 'package:wrapup_mobile/screens/catalog_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_detail_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_form_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_page.dart';
import 'package:wrapup_mobile/screens/groupbuy_supplier_page.dart';
import 'package:wrapup_mobile/screens/home_page.dart';
import 'package:wrapup_mobile/widgets/app_drawer.dart';

import 'groupbuy_test.dart'
    show FakeRequest, detailJson, umkm2, usePhoneScreen, wrap;

const _supplier = {'id': 9, 'username': 'eco', 'email': '', 'role': 'SUPPLIER'};
const _admin = {'id': 1, 'username': 'admin', 'email': '', 'role': 'ADMIN'};
const _others = [
  {'id': 21, 'username': 'umkm1', 'qty': 200},
  {'id': 22, 'username': 'umkm3', 'qty': 100},
];

FakeRequest _request(
  Map<String, dynamic>? user, [
  Map<String, dynamic Function(Map<String, dynamic>?)> routes = const {},
]) {
  final request = FakeRequest({
    '/auth/api/me/': (_) => user ?? {'error': 'Perlu login.'},
    ...routes,
  });
  if (user != null) {
    request
      ..loggedIn = true
      ..jsonData = Map<String, dynamic>.from(user);
  }
  return request;
}

Future<void> _show(WidgetTester tester, CookieRequest r, Widget page) async {
  usePhoneScreen(tester);
  await tester.pumpWidget(wrap(r, page));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Back dari tab modul kembali ke Beranda', (tester) async {
    await _show(
      tester,
      _request(null, {
        '/catalog/api/products/': (_) => {'results': []},
      }),
      const HomePage(),
    );
    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogPage), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(CatalogPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('Menu Admin hanya muncul untuk admin', (tester) async {
    for (final (user, visible) in [
      (null, false),
      (umkm2, false),
      (_supplier, false),
      (_admin, true),
      ({...umkm2, 'is_admin': true}, true),
    ]) {
      await _show(tester, _request(user), const Scaffold(body: AppDrawer()));
      expect(
        find.text('Menu Admin'),
        visible ? findsOneWidget : findsNothing,
        reason: '$user',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('AdminPage menolak akun biasa dan membuka Kelola Kampanye', (
    tester,
  ) async {
    await _show(tester, _request(umkm2), const AdminPage());
    expect(find.text('Halaman ini khusus akun admin.'), findsOneWidget);
    expect(find.text('Kelola Kampanye'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await _show(
      tester,
      _request(_admin, {
        '/groupbuy/api/campaigns/': (_) => {'results': []},
      }),
      const AdminPage(),
    );
    await tester.tap(find.text('Kelola Kampanye'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupbuyPage), findsOneWidget);
  });

  testWidgets('Admin bisa menghapus kampanye yang sudah punya peserta', (
    tester,
  ) async {
    final request = _request(_admin, {
      '/groupbuy/api/campaigns/1/': (_) => detailJson(participants: _others),
      '/groupbuy/api/campaigns/1/delete/': (_) => {'deleted': 1},
    });
    await _show(tester, request, const GroupbuyDetailPage(campaignId: 1));
    await tester.tap(find.text('Hapus Kampanye (Admin)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 peserta (300 pcs)'), findsOneWidget);
    await tester.tap(find.text('Hapus kampanye'));
    await tester.pumpAndSettle();
    expect(request.posted, ['/groupbuy/api/campaigns/1/delete/']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Supplier melihat kampanye produknya tanpa tombol gabung', (
    tester,
  ) async {
    final locked = detailJson(participants: _others, status: 'LOCKED');
    final request = _request(_supplier, {
      '/groupbuy/api/supplier/campaigns/': (_) => {
        'results': [
          locked,
          {...detailJson(participants: _others), 'id': 2},
        ],
      },
      '/groupbuy/api/campaigns/1/': (_) => locked,
    });
    await _show(tester, request, const GroupbuyPage());
    expect(find.byType(SupplierCampaignsPage), findsOneWidget);
    expect(find.text('1 siap diproses · 1 masih berjalan'), findsOneWidget);
    expect(find.text('Lihat & Gabung'), findsNothing);

    await tester.tap(find.text('Besek Bambu Premium').first);
    await tester.pumpAndSettle();
    expect(find.text('Peserta (2)'), findsOneWidget);
    expect(find.text('Gabung patungan'), findsNothing);
  });

  testWidgets('Supplier tanpa profil diarahkan melengkapi profil', (
    tester,
  ) async {
    final request = _request(_supplier, {
      '/groupbuy/api/supplier/campaigns/': (_) => {
        'error': 'Profil supplier belum dibuat.',
      },
    });
    await _show(tester, request, const SupplierCampaignsPage());
    expect(find.text('Lengkapi Profil'), findsOneWidget);
  });

  testWidgets('Kampanye gagal bisa dihapus pembuatnya, tidak bisa diubah', (
    tester,
  ) async {
    final request = _request(
      {...umkm2, 'username': 'umkm1'},
      {
        '/groupbuy/api/campaigns/1/': (_) =>
            detailJson(participants: [_others.first], status: 'FAILED'),
      },
    );
    await _show(tester, request, const GroupbuyDetailPage(campaignId: 1));
    expect(find.text('Batalkan Kampanye'), findsOneWidget);
    expect(find.text('Ubah Kampanye'), findsNothing);
  });

  testWidgets('Tamu melihat tombol Login di detail', (tester) async {
    final request = _request(null, {
      '/groupbuy/api/campaigns/1/': (_) => detailJson(participants: _others),
    });
    await _show(tester, request, const GroupbuyDetailPage(campaignId: 1));
    expect(find.widgetWithText(FilledButton, 'Login'), findsOneWidget);
  });

  testWidgets('Dari produk: daftar terfilter dan produk langsung terpilih', (
    tester,
  ) async {
    final request = _request(umkm2, {
      '/groupbuy/api/campaigns/': (_) => {'results': []},
      '/catalog/api/products/': (_) => {
        'results': [
          for (final (id, name) in [(3, 'Besek'), (4, 'Kotak Mendong')])
            {
              'id': id,
              'name': name,
              'supplier_name': 'Eco',
              'price': '1200.00',
              'min_order': 500,
            },
        ],
      },
    });
    await _show(
      tester,
      request,
      const GroupbuyPage(initialQuery: 'Kotak Mendong', initialProductId: 4),
    );
    expect(
      request.fetched,
      contains('/groupbuy/api/campaigns/?q=Kotak+Mendong'),
    );
    expect(find.text('Tidak ada kampanye yang cocok'), findsOneWidget);
    await tester.tap(find.text('Buat Kampanye'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupbuyFormPage), findsOneWidget);
    expect(find.text('Kotak Mendong · Eco'), findsOneWidget);
  });

  testWidgets('Daftar kosong tanpa filter tidak menyuruh reset filter', (
    tester,
  ) async {
    await _show(
      tester,
      _request(null, {
        '/groupbuy/api/campaigns/': (_) => {'results': []},
      }),
      const GroupbuyPage(),
    );
    expect(find.text('Belum ada kampanye patungan'), findsOneWidget);
    expect(find.text('Reset filter'), findsNothing);
  });

  testWidgets('Filter material memakai daftar dari server', (tester) async {
    await _show(
      tester,
      _request(null, {
        '/groupbuy/api/campaigns/': (_) => {'results': []},
        '/mock-api/materials/': (_) => {
          'results': [
            {'id': 77, 'name': 'Material Baru'},
          ],
        },
      }),
      const GroupbuyPage(),
    );
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Material Baru'), findsOneWidget);
    expect(find.text('Besek Bambu'), findsNothing);
  });
}
