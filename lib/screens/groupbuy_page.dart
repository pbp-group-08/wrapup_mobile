import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../widgets/wrapup_sheets.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_chrome.dart';
import 'catalog_page.dart';
import 'groupbuy_filter_sheet.dart';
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
  late final GroupbuyApi _api = GroupbuyApi(context.read<CookieRequest>());
  final _search = TextEditingController();

  CurrentUser? _user;
  bool _userLoaded = false;
  GroupbuyFilter _filter = const GroupbuyFilter();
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
        .catchError((_) {})
        .whenComplete(() {
          if (mounted) setState(() => _userLoaded = true);
        });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Campaign>> _fetch(GroupbuyFilter filter) => _api.campaigns(
    status: filter.status,
    mine: filter.mine,
    materialId: filter.materialId,
    foodGrade: filter.foodGrade,
    query: _search.text,
  );

  Future<List<Campaign>> _load() => _fetch(_filter);

  void _apply(GroupbuyFilter filter) {
    setState(() => _filter = filter);
    _refresh();
  }

  void _reset() {
    _search.clear();
    _apply(const GroupbuyFilter());
  }

  Future<void> _openFilter(BuildContext context) async {
    final result = await showGroupbuyFilter(
      context,
      initial: _filter,
      showMine: _user != null,
      count: (filter) async => (await _fetch(filter)).length,
    );
    if (result != null && mounted) _apply(result);
  }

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
    final isSupplier =
        isSupplierSession(context.read<CookieRequest>()) ||
        (_user != null && _user!.role.toUpperCase() == 'SUPPLIER');

    return Theme(
      data: groupbuyTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: groupbuyAppBar(
            context,
            username: _user?.username,
            showName: true,
            loaded: _userLoaded,
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const GroupbuyNavBar(atList: true),
          // Slotnya selalu terisi: kalau null lalu muncul, Scaffold memutar dan
          // memperbesar tombolnya.
          floatingActionButton: (_user?.isUmkm ?? false)
              ? _CreateButton(onTap: _openCreate)
              : const SizedBox.shrink(),
          body: isSupplier
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlowCard(
                      radius: 24,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            size: 40,
                            color: GroupbuyColors.ink,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Patungan Beli khusus akun UMKM',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: GroupbuyColors.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Akun Supplier dapat mengelola produk di Katalog dan memantau permintaan di Papan Kebutuhan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: GroupbuyColors.muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CatalogPage(),
                              ),
                              (_) => false,
                            ),
                            child: const Text('Buka Katalog Produk'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : FutureBuilder<List<Campaign>>(
            future: _campaigns,
            builder: (context, snapshot) {
              final loading = snapshot.connectionState != ConnectionState.done;
              final campaigns = snapshot.data ?? const <Campaign>[];
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  // Ruang bawah ekstra hanya kalau ada tombol melayang.
                  padding: EdgeInsets.only(
                    top: 4,
                    bottom: (_user?.isUmkm ?? false) ? 80 : 20,
                  ),
                  children: [
                    const _Hero(),
                    _SearchRow(
                      controller: _search,
                      onSearch: _refresh,
                      onFilter: () => _openFilter(context),
                      hasExtraFilter:
                          _filter.materialId != null ||
                          _filter.foodGrade ||
                          _filter.mine,
                    ),
                    _ChipStrip(filter: _filter, onChanged: _apply),
                    if (!loading && !snapshot.hasError)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                        child: Text(
                          '${campaigns.length} kampanye',
                          style: const TextStyle(
                            color: GroupbuyColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (loading)
                      const SkeletonCards()
                    else if (snapshot.hasError)
                      MessageView(
                        icon: Icons.cloud_off,
                        text: 'Gagal memuat kampanye.\n${snapshot.error}',
                        onRetry: _refresh,
                      )
                    else if (campaigns.isEmpty)
                      FadeIn(
                        key: const ValueKey('empty'),
                        duration: const Duration(milliseconds: 250),
                        scaleFrom: 0.95,
                        child: _EmptyState(onReset: _reset),
                      )
                    else
                      // Satu fade untuk seluruh daftar, supaya tidak berulang saat di-scroll.
                      FadeIn(
                        key: const ValueKey('cards'),
                        child: Column(
                          children: [
                            for (final campaign in campaigns)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                child: CampaignCard(
                                  campaign: campaign,
                                  onTap: () => _openDetail(campaign),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: GroupbuyFooter(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: GroupbuyColors.ink),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Patungan Beli',
                    style: TextStyle(
                      color: GroupbuyColors.ink,
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Patungan bareng, capai minimum order',
                  style: TextStyle(
                    color: GroupbuyColors.ink,
                    fontSize: 20,
                    height: 1.2,
                    letterSpacing: -0.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/groupbuy/tab-patungan.png',
              width: 36,
              height: 36,
              color: GroupbuyColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final bool hasExtraFilter;

  const _SearchRow({
    required this.controller,
    required this.onSearch,
    required this.onFilter,
    required this.hasExtraFilter,
  });

  @override
  Widget build(BuildContext context) {
    const hint = TextStyle(
      color: GroupbuyColors.muted,
      fontSize: 12,
      fontWeight: FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSearch(),
                style: hint.copyWith(color: GroupbuyColors.ink),
                decoration: InputDecoration(
                  hintText: 'Cari produk atau supplier',
                  hintStyle: hint,
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 9),
                    child: Image.asset(
                      'assets/groupbuy/search.png',
                      width: 19,
                      height: 19,
                      color: GroupbuyColors.ink,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Filter',
            onPressed: onFilter,
            style: IconButton.styleFrom(
              backgroundColor: GroupbuyColors.ink,
              fixedSize: const Size(44, 44),
            ),
            icon: Badge(
              isLabelVisible: hasExtraFilter,
              smallSize: 9,
              backgroundColor: GroupbuyColors.lime,
              child: Image.asset(
                'assets/groupbuy/sliders.png',
                width: 21,
                height: 21,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hanya status. Filter lain ada di sheet; titik di tombol filter menandai yang aktif.
class _ChipStrip extends StatelessWidget {
  final GroupbuyFilter filter;
  final ValueChanged<GroupbuyFilter> onChanged;

  const _ChipStrip({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final entry in GroupbuyFilter.statuses.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GroupbuyChip(
                label: entry.value,
                selected: filter.status == entry.key,
                onTap: () => onChanged(filter.withStatus(entry.key)),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptyState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
      child: Column(
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEEFBC2), Color(0xFFC8E7F4)],
              ),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 42,
              color: GroupbuyColors.ink,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Tidak ada kampanye yang cocok',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GroupbuyColors.ink,
              fontSize: 17,
              letterSpacing: -0.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ubah atau reset filter untuk melihat kampanye lain.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GroupbuyColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onReset, child: const Text('Reset filter')),
        ],
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CreateButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        elevation: 6,
        minimumSize: const Size(0, 43),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        textStyle: const TextStyle(
          fontFamily: groupbuyFont,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
      icon: Image.asset(
        'assets/groupbuy/plus.png',
        width: 19,
        height: 19,
        color: Colors.white,
      ),
      label: const Text('Buat Kampanye'),
    );
  }
}
