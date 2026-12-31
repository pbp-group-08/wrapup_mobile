import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../services/regions.dart';
import '../widgets/app_drawer.dart';
import '../widgets/need_ui.dart';
import '../widgets/wrapup_chrome.dart';
import '../widgets/wrapup_sheets.dart';
import 'login_page.dart';
import 'need_detail_page.dart';
import 'need_form_page.dart';

/// Halaman utama Papan Kebutuhan yang mengambil data langsung dari endpoint
/// GET /needs/api/needs/ dan mendukung pencarian, filter status, dan kebutuhan saya.
class NeedsPage extends StatefulWidget {
  const NeedsPage({super.key});

  @override
  State<NeedsPage> createState() => _NeedsPageState();
}

class _NeedsPageState extends State<NeedsPage> {
  late Future<List<Need>> _needsFuture;

  // Filter state
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'ALL'; // ALL, OPEN, FULFILLED
  bool _onlyMine = false;
  String? _province; // null = semua wilayah

  bool get _hasFilter =>
      _searchController.text.trim().isNotEmpty ||
      _selectedStatus != 'ALL' ||
      _onlyMine ||
      _province != null;

  void _resetFilters() {
    _searchController.clear();
    _selectedStatus = 'ALL';
    _onlyMine = false;
    _province = null;
    _refresh();
  }

  Future<void> _pickProvince() async {
    const all = 'Semua wilayah';
    final provinces = await fetchProvinces(context.read<CookieRequest>());
    if (!mounted) return;
    if (provinces.isEmpty) {
      showNeedSnackBar(
        context,
        'Daftar provinsi belum bisa dimuat. Coba lagi nanti.',
        isError: true,
      );
      return;
    }
    final picked = await showPickerSheet<String>(
      context,
      title: 'Pilih provinsi',
      options: [all, for (final province in provinces) province.name],
      labelOf: (name) => name,
      selected: _province ?? all,
    );
    if (picked == null || !mounted) return;
    _province = picked == all ? null : picked;
    _refresh();
  }

  @override
  void initState() {
    super.initState();
    _needsFuture = _fetchNeeds();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Need>> _fetchNeeds() async {
    final request = context.read<CookieRequest>();

    // Bangun URL dengan query parameter
    final params = <String>[];
    final q = _searchController.text.trim();
    if (q.isNotEmpty) {
      params.add('q=${Uri.encodeComponent(q)}');
    }
    if (_selectedStatus == 'OPEN' || _selectedStatus == 'FULFILLED') {
      params.add('status=$_selectedStatus');
    }
    if (_onlyMine) {
      params.add('mine=1');
    }
    if (_province != null) {
      params.add('province=${Uri.encodeQueryComponent(_province!)}');
    }

    final queryString = params.isNotEmpty ? '?${params.join('&')}' : '';
    final url = apiUrl('/needs/api/needs/$queryString');

    final response = await request.get(url);
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final results =
        (response['results'] as List? ?? []).cast<Map<String, dynamic>>();
    return results.map(Need.fromJson).toList();
  }

  Future<void> _refresh() async {
    final next = _fetchNeeds();
    setState(() {
      _needsFuture = next;
    });
    await next.catchError((_) => <Need>[]);
  }

  void _onSearchSubmitted(String _) {
    _refresh();
  }

  /// Hanya akun UMKM yang bisa posting; server juga menolaknya.
  bool _canCreateNeed(CookieRequest request) =>
      request.loggedIn &&
      !isSupplierSession(request) &&
      !isAdminSession(request);

  void _handleCreateNeed() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (!mounted) return;
      _refresh();
      if (!_canCreateNeed(request)) return;
    }

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NeedFormPage()),
    );
    if (created == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isLoggedIn = request.loggedIn;
    final canCreateNeed = _canCreateNeed(request);
    final username =
        isLoggedIn ? request.jsonData['username']?.toString() ?? '' : null;

    return Theme(
      data: needTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: needAppBar(
            context,
            username: username,
            onAfterLogin: _refresh,
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const NeedNavBar(atList: true),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: FutureBuilder<List<Need>>(
              future: _needsFuture,
              builder: (context, snapshot) {
                final needs = snapshot.data ?? [];
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData;
                final hasError = snapshot.hasError && !snapshot.hasData;

                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                  children: [
                    _buildHeroBanner(),
                    const SizedBox(height: 12),
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildFilterChips(isLoggedIn),
                    const SizedBox(height: 14),
                    _buildListHeader(isLoading ? null : needs.length),
                    const SizedBox(height: 12),
                    if (isLoading)
                      const SkeletonCards()
                    else if (hasError)
                      _Message(
                        icon: Icons.cloud_off,
                        text: 'Gagal memuat kebutuhan.\n${snapshot.error}',
                        onRetry: _refresh,
                      )
                    else if (needs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Text(
                              _hasFilter
                                  ? 'Tidak ada kebutuhan yang cocok dengan filter.'
                                  : 'Belum ada kebutuhan yang diposting.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: NeedUiColors.muted,
                              ),
                            ),
                            if (_hasFilter) ...[
                              const SizedBox(height: 12),
                              NeedPillButton(
                                label: 'Reset filter',
                                variant: NeedButtonVariant.outline,
                                onPressed: _resetFilters,
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      for (var i = 0; i < needs.length; i++) ...[
                        NeedCard(
                          need: needs[i],
                          onTap: () async {
                            final updated = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => NeedDetailPage(
                                  needId: needs[i].id,
                                  initialNeed: needs[i],
                                ),
                              ),
                            );
                            if (updated == true) {
                              _refresh();
                            }
                          },
                        ),
                        if (i < needs.length - 1) const SizedBox(height: 12),
                      ],
                  ],
                );
              },
            ),
          ),
          floatingActionButton: canCreateNeed || !isLoggedIn
              ? FloatingActionButton.extended(
                  onPressed: _handleCreateNeed,
                  backgroundColor: NeedUiColors.ink,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  icon: Icon(isLoggedIn ? Icons.add : Icons.login),
                  label: Text(
                    isLoggedIn ? 'Posting Kebutuhan' : 'Login untuk Posting',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NeedUiColors.heroStart, NeedUiColors.heroEnd],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: NeedUiColors.ink, width: 1),
                  ),
                  child: const Text(
                    'Papan Kebutuhan',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: NeedUiColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cari kemasan yang belum ada di katalog?',
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.5,
                    color: NeedUiColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/groupbuy/tab-kebutuhan.png',
              width: 32,
              height: 32,
              color: NeedUiColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      onSubmitted: _onSearchSubmitted,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 13, color: NeedUiColors.ink),
      decoration: InputDecoration(
        hintText: 'Judul atau jenis kemasan',
        hintStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: NeedUiColors.muted,
        ),
        prefixIcon: const Icon(Icons.search, size: 20, color: NeedUiColors.ink),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18, color: NeedUiColors.ink),
                onPressed: () {
                  _searchController.clear();
                  _refresh();
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: NeedUiColors.ink, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: NeedUiColors.ink, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: NeedUiColors.ink, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFilterChips(bool isLoggedIn) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'Semua',
            selected: !_hasFilter,
            onTap: _resetFilters,
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: _province ?? 'Semua wilayah',
            icon: Icons.keyboard_arrow_down,
            selected: _province != null,
            onTap: _pickProvince,
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Terbuka',
            selected: _selectedStatus == 'OPEN',
            onTap: () {
              setState(() => _selectedStatus = 'OPEN');
              _refresh();
            },
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Terpenuhi',
            selected: _selectedStatus == 'FULFILLED',
            onTap: () {
              setState(() => _selectedStatus = 'FULFILLED');
              _refresh();
            },
          ),
          if (isLoggedIn) ...[
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Kebutuhan saya',
              selected: _onlyMine,
              onTap: () {
                setState(() => _onlyMine = !_onlyMine);
                _refresh();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListHeader(int? count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Permintaan Terkini',
            softWrap: true,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: NeedUiColors.blue,
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            '$count kebutuhan',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: NeedUiColors.muted,
            ),
          ),
        ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : NeedUiColors.ink;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? NeedUiColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: selected
              ? null
              : Border.all(color: NeedUiColors.chipBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 2),
              Icon(icon, size: 16, color: color),
            ],
          ],
        ),
      ),
    );
  }
}

class NeedCard extends StatelessWidget {
  final Need need;
  final VoidCallback onTap;

  const NeedCard({
    super.key,
    required this.need,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NeedStyledCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: NeedPillBadge(
                  label: need.packagingType,
                  tone: NeedBadgeTone.outline,
                ),
              ),
              const SizedBox(width: 8),
              NeedPillBadge(
                label: need.statusLabel,
                tone: need.isFulfilled
                    ? NeedBadgeTone.fulfilled
                    : NeedBadgeTone.open,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            need.title,
            softWrap: true,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: NeedUiColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                const WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: NeedUiColors.danger,
                  ),
                ),
                TextSpan(
                  text: ' ${need.city} · Oleh: ${need.author}',
                ),
              ],
            ),
            softWrap: true,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: NeedUiColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Target: ${formatThousands(need.quantity)} pcs',
            softWrap: true,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: NeedUiColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          NeedPillButton(
            label: 'Lihat Detail',
            variant: NeedButtonVariant.dark,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final Future<void> Function() onRetry;

  const _Message({
    required this.icon,
    required this.text,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: NeedUiColors.ink),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.4, color: NeedUiColors.muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: NeedUiColors.ink,
                side: const BorderSide(color: NeedUiColors.ink),
                shape: const StadiumBorder(),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
