import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'screens/home_page.dart';
import 'services/session.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Satu CookieRequest untuk seluruh aplikasi. Data akun dipulihkan dulu sebelum halaman
  // pertama tampil, supaya request.jsonData sudah terisi setelah aplikasi ditutup-buka.
  final request = CookieRequest();
  await restoreSession(request);
  runApp(WrapUpApp(request: request));
}

class WrapUpApp extends StatelessWidget {
  /// Kalau null (misalnya di test), dibuat CookieRequest baru.
  final CookieRequest? request;

  const WrapUpApp({super.key, this.request});

  @override
  Widget build(BuildContext context) {
    // CookieRequest menyimpan cookie session Django, dipakai semua halaman untuk memanggil API.
    final app = MaterialApp(
      title: 'WrapUp',
      debugShowCheckedModeBanner: false,
      theme: buildWrapUpTheme(),
      home: const HomePage(),
    );
    void Function() listen(InheritedContext<CookieRequest?> e, CookieRequest _) {
      sessionChanges.addListener(e.markNeedsNotifyDependents);
      return () => sessionChanges.removeListener(e.markNeedsNotifyDependents);
    }

    final existing = request;
    if (existing != null) {
      return InheritedProvider<CookieRequest>.value(
        value: existing,
        startListening: listen,
        child: app,
      );
    }
    return InheritedProvider<CookieRequest>(
      create: (_) => CookieRequest(),
      startListening: listen,
      child: app,
    );
  }
}
