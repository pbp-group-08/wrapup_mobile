import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'screens/home_page.dart';
import 'theme.dart';

void main() {
  runApp(const WrapUpApp());
}

class WrapUpApp extends StatelessWidget {
  const WrapUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    // CookieRequest menyimpan cookie session Django, dipakai semua halaman untuk memanggil API.
    return Provider(
      create: (_) => CookieRequest(),
      child: MaterialApp(
        title: 'WrapUp',
        debugShowCheckedModeBanner: false,
        theme: buildWrapUpTheme(),
        home: const HomePage(),
      ),
    );
  }
}
