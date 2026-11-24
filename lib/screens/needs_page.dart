import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';

class NeedsPage extends StatelessWidget {
    const NeedsPage({super.key});

    @override
    Widget build(BuildContext context) {
        // Data dummy kebutuhan untuk visualisasi modul
        final List<Map<String, dynamic>> dummyNeeds = [
        {
            'title': 'Kardus Corrugated 20x20x10 cm',
            'requester': 'Toko Berkah Snack',
            'quantity': '500 pcs',
            'category': 'Packaging',
            'status': 'Mencari Supplier',
            'date': '18 Nov 2026',
            'description':
                'Dibutuhkan kardus tebal untuk packing pengiriman makanan ringan ke luar kota.',
        },
        {
            'title': 'Plastik Bubble Wrap 50m x 125cm',
            'requester': 'Studio Keramik Nara',
            'quantity': '10 roll',
            'category': 'Pengaman',
            'status': 'Mencari Supplier',
            'date': '17 Nov 2026',
            'description':
                'Mencari bubble wrap ekstra tebal untuk pelindung keramik pecah belah.',
        },
        {
            'title': 'Standing Pouch Sablon Custom 250gr',
            'requester': 'Kopi Senja Mandiri',
            'quantity': '1000 pcs',
            'category': 'Pouch',
            'status': 'Terpenuhi',
            'date': '15 Nov 2026',
            'description':
                'Sudah mendapatkan supplier untuk kemasan biji kopi sangrai.',
        },
        ];

        return Scaffold(
        appBar: AppBar(
            title: const Text(
            'Papan Kebutuhan',
            style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
            IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Filter kebutuhan diklik')),
                );
                },
            ),
            ],
        ),
        drawer: const AppDrawer(),
        body: ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: dummyNeeds.length,
            itemBuilder: (context, index) {
            final item = dummyNeeds[index];
            final bool isFulfilled = item['status'] == 'Terpenuhi';

            return Card(
                margin: const EdgeInsets.only(bottom: 14.0),
                elevation: 2.0,
                shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Expanded(
                            child: Text(
                            item['title']!,
                            style: const TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.bold,
                            ),
                            ),
                        ),
                        Container(
                            padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 4.0,
                            ),
                            decoration: BoxDecoration(
                            color: isFulfilled
                                ? Colors.green.shade100
                                : Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Text(
                            item['status']!,
                            style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.bold,
                                color: isFulfilled
                                    ? Colors.green.shade800
                                    : Colors.amber.shade900,
                            ),
                            ),
                        ),
                        ],
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                        'Oleh: ${item['requester']} • ${item['date']}',
                        style: TextStyle(
                        fontSize: 12.0,
                        color: Colors.grey.shade600,
                        ),
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                        item['description']!,
                        style: const TextStyle(fontSize: 14.0),
                    ),
                    const Divider(height: 20.0),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                        Row(
                            children: [
                            const Icon(Icons.inventory_2_outlined, size: 16),
                            const SizedBox(width: 4),
                            Text(
                                'Jumlah: ${item['quantity']}',
                                style: const TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w600,
                                ),
                            ),
                            ],
                        ),
                        OutlinedButton.icon(
                            icon: const Icon(Icons.handshake_outlined, size: 16),
                            label: const Text('Bantu Penuhi'),
                            onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                content: Text(
                                    'Aksi untuk "${item['title']}" segera hadir!',
                                ),
                                ),
                            );
                            },
                        ),
                        ],
                    ),
                    ],
                ),
                ),
            );
            },
        ),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                content: Text('Form Buat Kebutuhan Baru akan dibuka'),
                ),
            );
            },
            icon: const Icon(Icons.add),
            label: const Text('Buat Kebutuhan'),
        ),
        );
    }
}