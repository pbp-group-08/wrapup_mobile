import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/screens/home_page.dart';
import 'package:wrapup_mobile/widgets/app_drawer.dart';

Widget _app(CookieRequest request, Widget home) =>
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(home: home),
    );

void main() {
  testWidgets('Menu samping menyesuaikan status login', (tester) async {
    for (final loggedIn in [false, true]) {
      final request = CookieRequest()..loggedIn = loggedIn;
      await tester.pumpWidget(_app(request, const Scaffold(body: AppDrawer())));
      expect(find.text('Akun Saya'), loggedIn ? findsOneWidget : findsNothing);
      expect(
        find.text('Masuk / Daftar'),
        loggedIn ? findsNothing : findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Beranda memakai ikon status bar gelap', (tester) async {
    await tester.pumpWidget(_app(CookieRequest(), const HomePage()));
    await tester.pump();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('Akun SUPPLIER melihat Kampanye Produk Saya di drawer dan beranda', (
    tester,
  ) async {
    final supplierReq = CookieRequest()
      ..loggedIn = true
      ..jsonData = {'username': 'supplier_eco', 'role': 'SUPPLIER'};

    await tester.pumpWidget(_app(supplierReq, const Scaffold(body: AppDrawer())));
    expect(find.text('Patungan MOQ'), findsNothing);
    expect(find.text('Kampanye Produk Saya'), findsOneWidget);
    expect(find.text('Katalog Produk'), findsOneWidget);

    await tester.pumpWidget(_app(supplierReq, const HomePage()));
    await tester.pump();
    expect(find.text('Patungan Beli'), findsNothing);
    // Tombol utama dan kartu modul.
    expect(find.text('Kampanye Produk Saya'), findsNWidgets(2));
    expect(find.text('Lihat Katalog'), findsOneWidget);
  });
}
