import 'package:flutter/material.dart';

/// Tab "Menu" di paling kiri tab bar bawah, membuka menu samping.
///
/// Cara pakai di tab bar modul: jadikan `const MenuNavItem(),` anak pertama
/// `Row` tab, dan pastikan setiap halaman yang memakai tab bar itu punya
/// `drawer: const AppDrawer()`.
class MenuNavItem extends StatelessWidget {
  const MenuNavItem({super.key});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF62696B);
    return Expanded(
      child: InkWell(
        onTap: () => Scaffold.of(context).openDrawer(),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 29,
              child: Icon(Icons.menu_rounded, size: 22, color: color),
            ),
            SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Menu',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  color: color,
                  fontSize: 10,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
