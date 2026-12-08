import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/screens/groupbuy_style.dart';
import 'package:wrapup_mobile/widgets/app_drawer.dart';

void main() {
  testWidgets('Tab Menu membuka menu, logo tidak bisa diklik', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: CookieRequest(),
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              drawer: const AppDrawer(),
              appBar: groupbuyAppBar(context, username: 'umkm_nama_panjang'),
              bottomNavigationBar: const GroupbuyNavBar(),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('WRAP UP!'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsNothing);

    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
  });
}
