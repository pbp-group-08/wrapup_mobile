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

  testWidgets('Batas waktu: pilih tanggal di kalender', (tester) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + 7, 14, 30);
    final target = DateTime(now.year, now.month, now.day + 8);
    final results = await open(
      tester,
      (c) => showDeadlineSheet(c, initial: start),
      textScale: 1.3,
    );
    expect(find.text('1 minggu'), findsNothing);
    expect(find.text('09.00'), findsNothing);
    if (target.month != start.month) {
      await press(tester, find.byTooltip('Bulan berikutnya'));
    }
    await press(
      tester,
      find.byKey(ValueKey('day-${target.month}-${target.day}')),
    );
    await press(tester, find.textContaining('Pakai '));
    expect(results, [DateTime(target.year, target.month, target.day, 14, 30)]);
  });

  testWidgets('Batas waktu: jam bebas lewat roda', (tester) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + 7, 14, 30);
    final results = await open(
      tester,
      (c) => showDeadlineSheet(c, initial: start),
    );
    final minutes = find.byKey(const ValueKey('wheel-menit'));
    await tester.ensureVisible(minutes);
    await tester.pumpAndSettle();
    await tester.drag(minutes, const Offset(0, -34 * 3));
    await tester.pumpAndSettle();
    await press(tester, find.textContaining('Pakai '));
    final picked = results.single as DateTime;
    expect(picked.hour, 14, reason: 'jam awal dipertahankan');
    expect(picked.minute, greaterThan(30));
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
