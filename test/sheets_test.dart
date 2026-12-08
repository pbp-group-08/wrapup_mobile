import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapup_mobile/widgets/wrapup_sheets.dart';

/// Layar kecil dengan satu tombol yang membuka sheet dan menyimpan hasilnya.
Future<List<Object?>> open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext) show, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final results = <Object?>[];
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await show(context)),
          child: const Text('buka'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return results;
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Konfirmasi hanya true lewat tombol utama', (tester) async {
    for (final (label, expected) in [('Hapus', true), ('Tidak jadi', false)]) {
      final results = await open(
        tester,
        (c) => showConfirmSheet(
          c,
          title: 'Hapus?',
          message: 'Tidak bisa dikembalikan.',
          confirmLabel: 'Hapus',
        ),
        textScale: 1.3,
      );
      await press(tester, find.text(label));
      expect(results, [expected]);
    }
  });

  testWidgets('Batas waktu: pilihan cepat dan jam', (tester) async {
    final now = DateTime.now();
    final results = await open(
      tester,
      (c) => showDeadlineSheet(c, initial: now),
      textScale: 1.3,
    );
    await press(tester, find.text('2 minggu'));
    await press(tester, find.text('12.00'));
    await press(tester, find.textContaining('Pakai '));
    expect(results, [DateTime(now.year, now.month, now.day + 14, 12)]);
  });

  testWidgets('Batas waktu tidak pernah di masa lalu', (tester) async {
    final results = await open(
      tester,
      (c) => showDeadlineSheet(c, initial: DateTime(2000)),
    );
    await press(tester, find.textContaining('Pakai '));
    expect((results.single as DateTime).isAfter(DateTime.now()), isTrue);
  });

  testWidgets('Daftar pilihan bisa dicari', (tester) async {
    final results = await open(
      tester,
      (c) => showPickerSheet<String>(
        c,
        title: 'Pilih',
        options: ['Bambu', 'Kertas', 'Pandan', 'Jagung', 'Kraft', 'Goni'],
        labelOf: (o) => o,
      ),
    );
    await tester.enterText(find.byType(TextField), 'pan');
    await tester.pumpAndSettle();
    expect(find.text('Bambu'), findsNothing);
    await press(tester, find.text('Pandan'));
    expect(results, ['Pandan']);
  });
}
