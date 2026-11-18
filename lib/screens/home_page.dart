import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'groupbuy_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WrapUp')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: WrapUpColors.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Naik kelas ke kemasan ramah lingkungan',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Gabung patungan dengan UMKM lain untuk memenuhi minimum order pemasok.',
                  style: TextStyle(color: WrapUpColors.cream),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.groups_outlined, color: WrapUpColors.green),
              title: const Text('Patungan Beli'),
              subtitle: const Text('Lihat kampanye yang sedang berjalan'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GroupbuyPage()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
