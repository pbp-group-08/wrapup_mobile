
import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  // Dummy products for the initial catalog page.
  static const List<Map<String, dynamic>> products = [
    {
      'name': 'Kemasan Kertas',
      'price': 'Rp15.000',
      'supplier': 'Supplier A',
      'icon': Icons.inventory_2_outlined,
    },
    {
      'name': 'Botol Ramah Lingkungan',
      'price': 'Rp25.000',
      'supplier': 'Supplier B',
      'icon': Icons.recycling,
    },
    {
      'name': 'Tas Kain',
      'price': 'Rp20.000',
      'supplier': 'Supplier C',
      'icon': Icons.shopping_bag_outlined,
    },
    {
      'name': 'Kemasan Organik',
      'price': 'Rp30.000',
      'supplier': 'Supplier D',
      'icon': Icons.eco_outlined,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Produk'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      drawer: const AppDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Temukan Produk Terbaik',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Jelajahi berbagai produk dari supplier terpercaya.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),

            TextField(
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Produk Tersedia',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: GridView.builder(
                itemCount: products.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  final product = products[index];

                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Center(
                              child: Icon(
                                product['icon'] as IconData,
                                size: 55,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                          Text(
                            product['name'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product['supplier'] as String,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            product['price'] as String,
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
