import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:wrapup_mobile/screens/groupbuy_widgets.dart';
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

  testWidgets('Dialog konfirmasi memakai tema Patungan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirm(context, 'Judul', 'Isi'),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    final theme = Theme.of(tester.element(find.text('Ya')));
    expect(theme.colorScheme.primary, GroupbuyColors.ink);
  });
}
