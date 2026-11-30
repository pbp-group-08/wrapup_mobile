import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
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
  bool _isSearchVisible = false;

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

    final queryString = params.isNotEmpty ? '?${params.join('&')}' : '';
    final url = apiUrl('/needs/api/needs/$queryString');

    final response = await request.get(url);
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    final results = (response['results'] as List? ?? []).cast<Map<String, dynamic>>();
    return results.map(Need.fromJson).toList();
  }

  Future<void> _refresh() async {
    final next = _fetchNeeds();
    setState(() => _needsFuture = next);
    await next.catchError((_) => <Need>[]);
  }

  void _onSearchSubmitted(String _) {
    _refresh();
  }

  void _handleCreateNeed() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      final shouldLogin = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Perlu Masuk'),
          content: const Text(
            'Anda harus masuk terlebih dahulu untuk memposting kebutuhan kemasan baru.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: WrapUpColors.green),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Masuk'),
            ),
          ],
        ),
      );

      if (shouldLogin == true && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
        _refresh();
      }
      return;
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

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Papan Kebutuhan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(_isSearchVisible ? Icons.filter_alt_off : Icons.filter_list),
            tooltip: 'Filter & Pencarian',
            onPressed: () {
              setState(() {
                _isSearchVisible = !_isSearchVisible;
              });
            },
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          if (_isSearchVisible) _buildFilterSection(isLoggedIn),
          Expanded(
            child: FutureBuilder<List<Need>>(
              future: _needsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _Message(
                    icon: Icons.cloud_off,
                    text: 'Gagal memuat kebutuhan.\n${snapshot.error}',
                    onRetry: _refresh,
                  );
                }
                final needs = snapshot.data ?? [];
                if (needs.isEmpty) {
                  return _Message(
                    icon: Icons.inbox_outlined,
                    text: _onlyMine
                        ? 'Anda belum memiliki postingan kebutuhan.'
                        : 'Belum ada kebutuhan kemasan yang cocok dengan filter.',
                    onRetry: _refresh,
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: needs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = needs[index];
                      return NeedCard(
                        need: item,
                        onTap: () async {
                          final updated = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NeedDetailPage(
                                needId: item.id,
                                initialNeed: item,
                              ),
                            ),
                          );
                          if (updated == true) {
                            _refresh();
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleCreateNeed,
        backgroundColor: WrapUpColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Buat Kebutuhan'),
      ),
    );
  }

  Widget _buildFilterSection(bool isLoggedIn) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari judul atau jenis kemasan...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _refresh();
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onSubmitted: _onSearchSubmitted,
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _selectedStatus == 'ALL',
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedStatus = 'ALL');
                      _refresh();
                    }
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Mencari Supplier'),
                  selected: _selectedStatus == 'OPEN',
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedStatus = 'OPEN');
                      _refresh();
                    }
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Terpenuhi'),
                  selected: _selectedStatus == 'FULFILLED',
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedStatus = 'FULFILLED');
                      _refresh();
                    }
                  },
                ),
                if (isLoggedIn) ...[
                  const SizedBox(width: 12),
                  FilterChip(
                    avatar: const Icon(Icons.person, size: 16),
                    label: const Text('Kebutuhan Saya'),
                    selected: _onlyMine,
                    selectedColor: WrapUpColors.lime,
                    checkmarkColor: WrapUpColors.navy,
                    onSelected: (val) {
                      setState(() => _onlyMine = val);
                      _refresh();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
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
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      need.title,
                      style: const TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                        color: WrapUpColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    decoration: BoxDecoration(
                      color: need.isFulfilled ? Colors.green.shade100 : Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      need.statusLabel,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                        color: need.isFulfilled ? Colors.green.shade800 : Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              Text(
                'Oleh: ${need.author} • ${need.formattedDate}',
                style: TextStyle(
                  fontSize: 12.0,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                need.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.0, height: 1.4),
              ),
              const Divider(height: 20.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 16, color: WrapUpColors.green),
                      const SizedBox(width: 4),
                      Text(
                        '${need.quantity} pcs',
                        style: const TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 2),
                      Text(
                        need.city,
                        style: TextStyle(
                          fontSize: 13.0,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      minimumSize: const Size(0, 32),
                    ),
                    icon: const Icon(Icons.chevron_right, size: 16),
                    label: const Text('Detail', style: TextStyle(fontSize: 12)),
                    onPressed: onTap,
                  ),
                ],
              ),
            ],
          ),
        ),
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
            Icon(icon, size: 48, color: WrapUpColors.navy),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
