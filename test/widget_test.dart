import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapup_mobile/main.dart';
import 'package:wrapup_mobile/models/campaign.dart';
import 'package:wrapup_mobile/screens/groupbuy_page.dart';

void main() {
  final sample = {
    'id': 1,
    'product': 3,
    'product_name': 'Box Kertas Daur Ulang',
    'supplier_name': 'Eco Pack',
    'target_qty': 500,
    'unit_price': '1500.00',
    'committed_qty': 200,
    'progress_percent': 40,
    'status': 'OPEN',
    'deadline': '2026-12-01T10:00:00+07:00',
    'creator': 'umkm1',
    'created_at': '2026-11-10T09:00:00+07:00',
  };

  test('Campaign.fromJson membaca balasan API groupbuy', () {
    final c = Campaign.fromJson(sample);
    expect(c.productName, 'Box Kertas Daur Ulang');
    expect(c.unitPrice, '1500.00');
    expect(c.remainingQty, 300);
    expect(c.statusLabel, 'Terbuka');
  });

  testWidgets('Beranda tampil dan drawer berisi semua halaman modul', (
    tester,
  ) async {
    await tester.pumpWidget(const WrapUpApp());
    expect(find.text('Patungan Kemasan Ramah Lingkungan'), findsOneWidget);
    for (final label in ['Mulai Sekarang', 'Login', 'Katalog Produk']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.byKey(const Key('wrapup-menu-button')));
    await tester.pumpAndSettle();
    for (final title in [
      'Patungan MOQ',
      'Katalog Produk',
      'Review & Rating',
      'Papan Kebutuhan',
      'Supplier',
      'Masuk / Daftar',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const Key('wrapup-menu-panel')),
          matching: find.text(title),
        ),
        findsOneWidget,
        reason: title,
      );
    }
  });

  testWidgets('Kartu kampanye menampilkan progres dan status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CampaignCard(campaign: Campaign.fromJson(sample))),
      ),
    );
    expect(find.text('200 / 500 pcs'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Terbuka'), findsOneWidget);
  });
}
