import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../theme.dart';
import 'supplier_profile_page.dart';

/// halaman detail profil pemasok dari `/suppliers/api/<id>/`.
class SupplierDetailPage extends StatefulWidget {
  final int supplierId;
  final Supplier? initialSupplier;

  const SupplierDetailPage({
    super.key,
    required this.supplierId,
    this.initialSupplier,
  });

  @override
  State<SupplierDetailPage> createState() => _SupplierDetailPageState();
}

class _SupplierDetailPageState extends State<SupplierDetailPage> {
  Supplier? _supplier;
  bool _isLoading = true;
  bool _isDeleting = false;
  bool _hasChanges = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _supplier = widget.initialSupplier;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchSupplierDetail();
    });
  }

  // cek kepemilikan profil berdasarkan user id atau username
  bool _isOwner(CookieRequest request, Supplier? supplier) {
    if (!request.loggedIn || supplier == null) return false;
    final rawUserId = request.jsonData['id'];
    if (rawUserId != null) {
      final parsedId = rawUserId is int
          ? rawUserId
          : int.tryParse(rawUserId.toString());
      if (parsedId != null && parsedId == supplier.user) {
        return true;
      }
    }
    final currentUsername = request.jsonData['username']?.toString();
    return currentUsername != null &&
        currentUsername.isNotEmpty &&
        currentUsername == supplier.username;
  }

  Future<void> _fetchSupplierDetail() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await request.get(
        apiUrl('/suppliers/api/${widget.supplierId}/'),
      );
      if (!mounted) return;

      if (response is Map && response['id'] != null) {
        setState(() {
          _supplier = Supplier.fromJson(Map<String, dynamic>.from(response));
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = (response is Map && response['error'] != null)
              ? response['error'].toString()
              : 'Profil pemasok tidak ditemukan.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail pemasok: $e';
        _isLoading = false;
      });
    }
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

  Future<void> _openEditProfile(Supplier supplier) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierProfilePage(initialProfile: supplier),
      ),
    );
    if (updated == true && mounted) {
      _hasChanges = true;
      await _fetchSupplierDetail();
    }
  }

  Future<void> _confirmAndDelete(Supplier supplier) async {
    if (_isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Profil Pemasok'),
        content: Text(
          'Yakin ingin menghapus profil "${supplier.businessName}"?',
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

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final request = context.read<CookieRequest>();

    try {
      final response = await request.postJson(
        apiUrl('/suppliers/api/${supplier.id}/delete/'),
        jsonEncode({}),
      );
      if (!mounted) return;

      if (response is Map && response['error'] != null) {
        _showSnackBar(response['error'].toString(), isError: true);
      } else {
        _showSnackBar('Profil pemasok berhasil dihapus.', isError: false);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal menghapus profil: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final supplier = _supplier;
    final isOwner = _isOwner(request, supplier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // kembalikan status perubahan ke halaman daftar saat kembali
        if (!didPop) {
          Navigator.pop(context, _hasChanges);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Pemasok'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          actions: [
            if (isOwner && supplier != null) ...[
              IconButton(
                tooltip: 'Ubah Profil',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _openEditProfile(supplier),
              ),
              IconButton(
                tooltip: 'Hapus Profil',
                icon: const Icon(Icons.delete_outline),
                onPressed: _isDeleting ? null : () => _confirmAndDelete(supplier),
              ),
            ],
          ],
        ),
        body: _buildBody(supplier, isOwner),
      ),
    );
  }

  Widget _buildBody(Supplier? supplier, bool isOwner) {
    if (_isLoading && supplier == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && supplier == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade600),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _fetchSupplierDetail,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (supplier == null) return const SizedBox.shrink();

    final badgeBg = supplier.isVerified
        ? WrapUpColors.lime
        : Colors.grey.shade200;
    final badgeFg = supplier.isVerified
        ? WrapUpColors.navy
        : Colors.grey.shade700;

    return RefreshIndicator(
      onRefresh: _fetchSupplierDetail,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: WrapUpColors.green.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          size: 46,
                          color: WrapUpColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              supplier.isVerified
                                  ? Icons.verified_outlined
                                  : Icons.schedule_outlined,
                              size: 15,
                              color: badgeFg,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              supplier.verificationLabel,
                              style: TextStyle(
                                color: badgeFg,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      supplier.businessName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: WrapUpColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '@${supplier.username}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    _InfoRow(
                      icon: Icons.map_outlined,
                      label: 'Provinsi',
                      value: supplier.province.isNotEmpty
                          ? supplier.province
                          : '-',
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.location_city_outlined,
                      label: 'Kota / Kabupaten',
                      value: supplier.city.isNotEmpty ? supplier.city : '-',
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.place_outlined,
                      label: 'Alamat Lengkap',
                      value: supplier.address.isNotEmpty
                          ? supplier.address
                          : '-',
                    ),
                    const Divider(height: 28),
                    const Text(
                      'Deskripsi Usaha',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: WrapUpColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      supplier.description.isNotEmpty
                          ? supplier.description
                          : 'Belum ada deskripsi usaha.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isOwner) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: WrapUpColors.navy),
                        foregroundColor: WrapUpColors.navy,
                      ),
                      onPressed: () => _openEditProfile(supplier),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Ubah Profil'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.red.shade700,
                      ),
                      onPressed: _isDeleting
                          ? null
                          : () => _confirmAndDelete(supplier),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(
                        _isDeleting ? 'Menghapus...' : 'Hapus Profil',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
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
          width: 124,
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
