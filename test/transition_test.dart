import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapup_mobile/theme.dart';

void main() {
  testWidgets('Pindah halaman langsung, tanpa animasi', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWrapUpTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Text('halaman dua')),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump();

    expect(find.text('halaman dua'), findsOneWidget);
    expect(
      find.text('buka'),
      findsNothing,
      reason: 'halaman lama sudah hilang',
    );
  });
}
