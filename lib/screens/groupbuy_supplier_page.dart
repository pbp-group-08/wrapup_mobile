import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../widgets/wrapup_sheets.dart';
import 'groupbuy_detail_page.dart';
import 'groupbuy_widgets.dart';
import 'supplier_profile_page.dart';

/// Kampanye patungan atas produk milik supplier yang login, sama seperti
/// halaman "Kampanye Produk Saya" di web. Hanya bisa dilihat, tidak bisa gabung.
class SupplierCampaignsPage extends StatefulWidget {
  const SupplierCampaignsPage({super.key});

  @override
  State<SupplierCampaignsPage> createState() => _SupplierCampaignsPageState();
}

class _SupplierCampaignsPageState extends State<SupplierCampaignsPage> {
  late final CookieRequest _request = context.read<CookieRequest>();
  late final GroupbuyApi _api = GroupbuyApi(_request);
  late Future<List<Campaign>> _campaigns = _api.supplierCampaigns();

  Future<void> _refresh() async {
    final next = _api.supplierCampaigns();
    setState(() {
      _campaigns = next;
    });
    await next.catchError((_) => <Campaign>[]);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: groupbuyTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: groupbuyAppBar(
            context,
            username: _request.jsonData['username']?.toString(),
            showName: true,
          ),
          bottomNavigationBar: const GroupbuyNavBar(atList: true),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                const Text(
                  'Kampanye Produk Saya',
                  style: TextStyle(
                    color: GroupbuyColors.ink,
                    fontSize: 24,
                    letterSpacing: -0.7,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Patungan UMKM atas produk Anda. Status Terkunci berarti minimum '
                  'order tercapai dan siap diproses.',
                  style: TextStyle(
                    color: GroupbuyColors.muted,
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<Campaign>>(
                  future: _campaigns,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const SkeletonCards();
                    }
                    if (snapshot.hasError) return _error(snapshot.error!);
                    return _list(snapshot.data!);
                  },
                ),
                const SizedBox(height: 16),
                const GroupbuyFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _error(Object error) {
    // Balasan server untuk supplier yang belum mengisi profil.
    if (error is ApiException && error.message.contains('Profil supplier')) {
      return _Notice(
        text:
            'Lengkapi profil supplier dulu, supaya produk dan kampanyenya bisa '
            'muncul di sini.',
        actionLabel: 'Lengkapi Profil',
        onAction: () => _open(const SupplierProfilePage()),
      );
    }
    return MessageView(
      icon: Icons.cloud_off,
      text: 'Gagal memuat kampanye.\n$error',
      onRetry: _refresh,
    );
  }

  Widget _list(List<Campaign> campaigns) {
    if (campaigns.isEmpty) {
      return const _Notice(
        text: 'Belum ada kampanye patungan untuk produk Anda.',
      );
    }
    final locked = campaigns.where((c) => c.status == 'LOCKED').length;
    final open = campaigns.where((c) => c.isOpen).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$locked siap diproses · $open masih berjalan',
          style: const TextStyle(
            color: GroupbuyColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        for (final campaign in campaigns)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: CampaignCard(
              campaign: campaign,
              actionLabel: 'Lihat Detail',
              onTap: () => _open(GroupbuyDetailPage(campaignId: campaign.id)),
            ),
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Notice({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GroupbuyColors.ink,
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
