import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../theme.dart';
import 'need_form_page.dart';

/// Halaman detail untuk melihat informasi lengkap satu kebutuhan kemasan
/// serta aksi edit, hapus, dan tandai terpenuhi untuk author.
class NeedDetailPage extends StatefulWidget {
  final int needId;
  final Need? initialNeed;

  const NeedDetailPage({
    super.key,
    required this.needId,
    this.initialNeed,
  });

  @override
  State<NeedDetailPage> createState() => _NeedDetailPageState();
}

class _NeedDetailPageState extends State<NeedDetailPage> {
  late Future<Need> _needFuture;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _needFuture = _fetchNeedDetail();
  }

  Future<Need> _fetchNeedDetail() async {
    final request = context.read<CookieRequest>();
    final response = await request.get(apiUrl('/needs/api/needs/${widget.needId}/'));
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    return Need.fromJson(Map<String, dynamic>.from(response as Map));
  }

  void _refresh() {
    setState(() {
      _needFuture = _fetchNeedDetail();
    });
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : WrapUpColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _extractErrorMessage(dynamic response) {
    if (response is Map) {
      if (response['error'] != null) {
        return response['error'].toString();
      }
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = <String>[];
        for (final entry in errors.entries) {
          final value = entry.value;
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  Future<void> _handleFulfill(Need need) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Terpenuhi'),
        content: const Text(
          'Apakah Anda yakin kebutuhan ini sudah terpenuhi oleh supplier?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: WrapUpColors.green),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Terpenuhi'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isActionLoading = true);
    final request = context.read<CookieRequest>();
    try {
      final response = await request.postJson(
        apiUrl('/needs/api/needs/${need.id}/fulfill/'),
        jsonEncode({}),
      );

      if (response is Map && response['status'] == 'FULFILLED') {
        _showSnackBar('Kebutuhan berhasil ditandai sebagai terpenuhi!', isError: false);
        _refresh();
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menandai terpenuhi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleDelete(Need need) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kebutuhan'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus kebutuhan ini? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isActionLoading = true);
    final request = context.read<CookieRequest>();
    try {
      final response = await request.postJson(
        apiUrl('/needs/api/needs/${need.id}/delete/'),
        jsonEncode({}),
      );

      if (response is Map && response['deleted'] != null) {
        _showSnackBar('Kebutuhan berhasil dihapus.', isError: false);
        if (mounted) Navigator.pop(context, true);
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menghapus kebutuhan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleEdit(Need need) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NeedFormPage(need: need),
      ),
    );
    if (updated == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final currentUsername = request.jsonData['username']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kebutuhan'),
      ),
      body: FutureBuilder<Need>(
        future: _needFuture,
        initialData: widget.initialNeed,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text('Gagal memuat detail kebutuhan:\n${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _refresh, child: const Text('Coba Lagi')),
                  ],
                ),
              ),
            );
          }

          final need = snapshot.data!;
          final bool isAuthor = request.loggedIn && currentUsername != null && currentUsername == need.author;

          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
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
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                  color: WrapUpColors.navy,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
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
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'Diposting oleh ${need.author}',
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              need.formattedDate,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        _InfoRow(
                          icon: Icons.category_outlined,
                          label: 'Jenis Kemasan',
                          value: need.packagingType,
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.inventory_2_outlined,
                          label: 'Estimasi Jumlah',
                          value: '${need.quantity} pcs',
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Wilayah',
                          value: '${need.city}, ${need.province}',
                        ),
                        const Divider(height: 28),
                        const Text(
                          'Deskripsi Kebutuhan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: WrapUpColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          need.description,
                          style: const TextStyle(fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (isAuthor) ...[
                  Card(
                    color: WrapUpColors.cream,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Kelola Kebutuhan Anda',
                            style: TextStyle(fontWeight: FontWeight.bold, color: WrapUpColors.navy),
                          ),
                          const SizedBox(height: 12),
                          if (!need.isFulfilled) ...[
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: WrapUpColors.green,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Tandai Sebagai Terpenuhi'),
                              onPressed: _isActionLoading ? null : () => _handleFulfill(need),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Ubah Informasi Kebutuhan'),
                              onPressed: _isActionLoading ? null : () => _handleEdit(need),
                            ),
                            const SizedBox(height: 8),
                          ],
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Hapus Kebutuhan'),
                            onPressed: _isActionLoading ? null : () => _handleDelete(need),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: WrapUpColors.green,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              need.isFulfilled
                                  ? 'Kebutuhan ini telah terpenuhi oleh supplier.'
                                  : 'Tertarik memenuhi kebutuhan ini? Hubungi pelaku usaha melalui fitur pesan atau katalog kemasan.',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: WrapUpColors.green),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
