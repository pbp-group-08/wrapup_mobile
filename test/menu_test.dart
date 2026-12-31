import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/screens/groupbuy_style.dart';
import 'package:wrapup_mobile/screens/login_page.dart';
import 'package:wrapup_mobile/widgets/app_drawer.dart';
import 'package:wrapup_mobile/widgets/wrapup_chrome.dart';

void main() {
  testWidgets(
    'Pill kanan atas membuka menu di layar sempit, logo tidak bisa diklik, navbar tanpa tab Menu',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: CookieRequest(),
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                drawer: const AppDrawer(),
                appBar: groupbuyAppBar(
                  context,
                  username: 'umkm_nama_panjang',
                  showName: true,
                ),
                bottomNavigationBar: const GroupbuyNavBar(),
              ),
            ),
          ),
        ),
      );

      expect(find.descendant(
        of: find.byType(WrapUpNavBar),
        matching: find.text('Menu'),
      ), findsNothing);

      await tester.tap(find.text('WRAP UP!'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsNothing);

      await tester.tap(find.byKey(const Key('wrapup-menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wrapup-menu-panel')), findsOneWidget);
    },
  );

  testWidgets('WrapUpNavBar menampilkan tab Kampanye untuk akun SUPPLIER', (
    tester,
  ) async {
    final supplierReq = CookieRequest()
      ..loggedIn = true
      ..jsonData = {'username': 'eco_pack', 'role': 'SUPPLIER'};

    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: supplierReq,
        child: const MaterialApp(
          home: Scaffold(
            bottomNavigationBar: WrapUpNavBar(activeTab: WrapUpTab.catalog),
          ),
        ),
      ),
    );

    expect(find.text('Katalog'), findsOneWidget);
    expect(find.text('Patungan'), findsNothing);
    expect(find.text('Kampanye'), findsOneWidget);
    expect(find.text('Supplier'), findsOneWidget);
    expect(find.text('Kebutuhan'), findsOneWidget);
  });

  testWidgets('Avatar akun di kanan atas wrapUpAppBar membuka LoginPage', (
    tester,
  ) async {
    final loggedInReq = CookieRequest()
      ..loggedIn = true
      ..jsonData = {'username': 'umkm_kopi', 'role': 'UMKM'};

    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: loggedInReq,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              appBar: wrapUpAppBar(
                context,
                username: 'umkm_kopi',
                showName: true,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('wrapup-account-button')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
