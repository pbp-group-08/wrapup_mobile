import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/campaign.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';

/// Daftar kampanye patungan dari /groupbuy/api/campaigns/.
class GroupbuyPage extends StatefulWidget {
  const GroupbuyPage({super.key});

  @override
  State<GroupbuyPage> createState() => _GroupbuyPageState();
}

class _GroupbuyPageState extends State<GroupbuyPage> {
  late Future<List<Campaign>> _campaigns;

  @override
  void initState() {
    super.initState();
    _campaigns = _fetchCampaigns();
  }

  Future<List<Campaign>> _fetchCampaigns() async {
    final request = context.read<CookieRequest>();
    final response = await request.get(apiUrl('/groupbuy/api/campaigns/'));
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final results = (response['results'] as List).cast<Map<String, dynamic>>();
    return results.map(Campaign.fromJson).toList();
  }

  Future<void> _refresh() async {
    final next = _fetchCampaigns();
    setState(() => _campaigns = next);
    await next.catchError((_) => <Campaign>[]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Patungan Beli')),
      drawer: const AppDrawer(),
      body: FutureBuilder<List<Campaign>>(
        future: _campaigns,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Message(
              icon: Icons.cloud_off,
              text: 'Gagal memuat kampanye.\n${snapshot.error}',
              onRetry: _refresh,
            );
          }
          final campaigns = snapshot.data!;
          if (campaigns.isEmpty) {
            return _Message(
              icon: Icons.inbox_outlined,
              text: 'Belum ada kampanye patungan.',
              onRetry: _refresh,
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: campaigns.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => CampaignCard(campaign: campaigns[i]),
            ),
          );
        },
      ),
    );
  }
}

class CampaignCard extends StatelessWidget {
  final Campaign campaign;

  const CampaignCard({super.key, required this.campaign});

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.productName,
                    style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                _StatusBadge(campaign: c),
              ],
            ),
            const SizedBox(height: 4),
            Text(c.supplierName, style: textTheme.bodySmall),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: c.progressPercent / 100,
                minHeight: 8,
                backgroundColor: WrapUpColors.cream,
                color: WrapUpColors.green,
              ),
            ),
            const SizedBox(height: 8),
            Text('${c.committedQty} / ${c.targetQty} pcs (${c.progressPercent}%)'),
            const SizedBox(height: 4),
            Text(
              'Rp${c.unitPrice} per pcs · Deadline ${_formatDate(c.deadline)}',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}.${two(d.minute)}';
  }
}

class _StatusBadge extends StatelessWidget {
  final Campaign campaign;

  const _StatusBadge({required this.campaign});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (campaign.status) {
      'OPEN' => (WrapUpColors.lime, WrapUpColors.navy),
      'LOCKED' => (WrapUpColors.green, Colors.white),
      _ => (Colors.grey.shade300, Colors.black87),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        campaign.statusLabel,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final Future<void> Function() onRetry;

  const _Message({required this.icon, required this.text, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: WrapUpColors.navy),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
