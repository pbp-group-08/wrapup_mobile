import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../widgets/app_drawer.dart';
import 'groupbuy_detail_page.dart';
import 'groupbuy_form_page.dart';
import 'groupbuy_widgets.dart';

export 'groupbuy_widgets.dart' show CampaignCard;

/// Daftar kampanye patungan dari /groupbuy/api/campaigns/, dengan filter seperti di web.
class GroupbuyPage extends StatefulWidget {
  const GroupbuyPage({super.key});

  @override
  State<GroupbuyPage> createState() => _GroupbuyPageState();
}

class _GroupbuyPageState extends State<GroupbuyPage> {
  static const _statuses = {
    null: 'Semua',
    'OPEN': 'Terbuka',
    'LOCKED': 'Terkunci',
    'FAILED': 'Gagal',
  };

  late final GroupbuyApi _api = GroupbuyApi(context.read<CookieRequest>());
  final _search = TextEditingController();

  CurrentUser? _user;
  String? _status;
  bool _mine = false;
  late Future<List<Campaign>> _campaigns;

  @override
  void initState() {
    super.initState();
    _campaigns = _load();
    _api
        .currentUser()
        .then((user) {
          if (mounted) setState(() => _user = user);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Campaign>> _load() =>
      _api.campaigns(status: _status, mine: _mine, query: _search.text);

  Future<void> _refresh() async {
    final next = _load();
    // Blok {} supaya callback setState tidak mengembalikan Future (setState menolaknya).
    setState(() {
      _campaigns = next;
    });
    await next.catchError((_) => <Campaign>[]);
  }

  Future<void> _openDetail(Campaign campaign) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupbuyDetailPage(campaignId: campaign.id),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _openCreate() async {
    final created = await Navigator.push<Campaign>(
      context,
      MaterialPageRoute(builder: (_) => const GroupbuyFormPage()),
    );
    if (created == null || !mounted) return;
    showMessage(context, 'Kampanye ${created.productName} berhasil dibuat.');
    await _refresh();
    if (mounted) _openDetail(created);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Patungan Beli')),
      drawer: const AppDrawer(),
      floatingActionButton: (_user?.isUmkm ?? false)
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              icon: const Icon(Icons.add),
              label: const Text('Buat kampanye'),
            )
          : null,
      body: Column(
        children: [
          _Filters(
            search: _search,
            statuses: _statuses,
            status: _status,
            mine: _mine,
            showMine: _user != null,
            onSearch: _refresh,
            onStatus: (value) {
              setState(() => _status = value);
              _refresh();
            },
            onMine: (value) {
              setState(() => _mine = value);
              _refresh();
            },
          ),
          Expanded(
            child: FutureBuilder<List<Campaign>>(
              future: _campaigns,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return MessageView(
                    icon: Icons.cloud_off,
                    text: 'Gagal memuat kampanye.\n${snapshot.error}',
                    onRetry: _refresh,
                  );
                }
                final campaigns = snapshot.data!;
                if (campaigns.isEmpty) {
                  return MessageView(
                    icon: Icons.inbox_outlined,
                    text: 'Tidak ada kampanye yang cocok.',
                    onRetry: _refresh,
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: campaigns.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => CampaignCard(
                      campaign: campaigns[i],
                      onTap: () => _openDetail(campaigns[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final TextEditingController search;
  final Map<String?, String> statuses;
  final String? status;
  final bool mine;
  final bool showMine;
  final VoidCallback onSearch;
  final ValueChanged<String?> onStatus;
  final ValueChanged<bool> onMine;

  const _Filters({
    required this.search,
    required this.statuses,
    required this.status,
    required this.mine,
    required this.showMine,
    required this.onSearch,
    required this.onStatus,
    required this.onMine,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: InputDecoration(
              hintText: 'Cari produk atau pemasok',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in statuses.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: status == entry.key,
                      onSelected: (_) => onStatus(entry.key),
                    ),
                  ),
                if (showMine)
                  FilterChip(
                    label: const Text('Kampanye saya'),
                    selected: mine,
                    onSelected: onMine,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
