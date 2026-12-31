import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_sheets.dart';
import 'reviews_page.dart';
import 'supplier_profile_page.dart';
import 'suppliers_style.dart';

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
        final err = (response is Map && response['error'] != null)
            ? response['error'].toString()
            : 'Profil supplier tidak ditemukan.';
        final isNotFound = err.toLowerCase().contains('tidak ditemukan') ||
            err.toLowerCase().contains('not found');
        if (isNotFound && _supplier != null && Navigator.canPop(context)) {
          Navigator.pop(context, true);
          return;
        }
        setState(() {
          if (isNotFound) _supplier = null;
          _errorMessage = err;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail supplier: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _openEditProfile(Supplier supplier) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierProfilePage(initialProfile: supplier),
      ),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      Navigator.pop(context, true);
      return;
    }
    if (result == true) {
      _hasChanges = true;
      await _fetchSupplierDetail();
    }
  }

  Future<void> _openReviews(Supplier supplier) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewsPage(initialSupplierId: supplier.id),
      ),
    );
  }

  Future<void> _confirmAndDelete(Supplier supplier) async {
    if (_isDeleting) return;

    final confirmed = await showConfirmSheet(
      context,
      title: 'Hapus Profil Supplier?',
      message:
          'Profil "${supplier.businessName}" beserta semua produk dan kampanye '
          'patungannya akan dihapus dan tidak bisa dikembalikan.',
      confirmLabel: 'Hapus Profil',
      cancelLabel: 'Batal',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    final request = context.read<CookieRequest>();

    try {
      final response = await request.postJson(
        apiUrl('/suppliers/api/${supplier.id}/delete/'),
        jsonEncode({}),
      );
      if (!mounted) return;

      if (response is Map && response['error'] != null) {
        showSupplierSnackBar(
          context,
          response['error'].toString(),
          isError: true,
        );
      } else {
        showSupplierSnackBar(
          context,
          'Profil supplier berhasil dihapus.',
          isError: false,
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      showSupplierSnackBar(
        context,
        'Gagal menghapus profil: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final supplier = _supplier;
    final isOwner = _isOwner(request, supplier);

    return Theme(
      data: suppliersTheme(context),
      child: Builder(
        builder: (context) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            // kembalikan status perubahan ke halaman daftar saat kembali
            if (!didPop) {
              Navigator.pop(context, _hasChanges);
            }
          },
          child: Scaffold(
            appBar: suppliersAppBar(
              context,
              username: activeUsername,
              onAfterLogin: () {
                if (mounted) setState(() {});
              },
            ),
            drawer: const AppDrawer(),
            bottomNavigationBar: const SupplierNavBar(),
            body: _buildBody(supplier, isOwner),
          ),
        ),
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
              const Icon(
                Icons.error_outline,
                size: 48,
                color: SupplierColors.red,
              ),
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

    return RefreshIndicator(
      onRefresh: _fetchSupplierDetail,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          SupplierBackRow(
            label: 'Daftar Supplier',
            onTap: () => Navigator.pop(context, _hasChanges),
          ),
          const SizedBox(height: 10),
          // kartu identitas sesuai desain figma detail supplier
          SupplierGlowCard(
            radius: 28,
            border: 3,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SupplierVerifiedBadge(
                  isVerified: supplier.isVerified,
                  label: supplier.isVerified
                      ? 'Terverifikasi'
                      : 'Belum Verifikasi',
                ),
                const SizedBox(height: 10),
                Text(
                  supplier.businessName,
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: SupplierColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.location_on,
                        size: 14,
                        color: Color(0xFFE53935),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        supplier.locationLabel,
                        style: const TextStyle(
                          fontFamily: suppliersFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SupplierColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Alamat Lengkap',
                  style: TextStyle(
                    fontFamily: suppliersFont,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: SupplierColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  supplier.address.isNotEmpty ? supplier.address : '-',
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SupplierColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // kartu deskripsi dan tombol lihat ulasan sesuai figma
          SupplierGlowCard(
            radius: 28,
            border: 3,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontFamily: suppliersFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: SupplierColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  supplier.description.isNotEmpty
                      ? supplier.description
                      : 'Belum ada deskripsi usaha.',
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                    color: SupplierColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _openReviews(supplier),
                  icon: const Icon(Icons.auto_awesome, size: 15),
                  label: const Text('Lihat Ulasan'),
                ),
              ],
            ),
          ),
          if (isOwner) ...[
            const SizedBox(height: 12),
            SupplierGlowCard(
              radius: 28,
              border: 3,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Kelola Profil Anda',
                    style: TextStyle(
                      fontFamily: suppliersFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: SupplierColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openEditProfile(supplier),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Ubah Profil'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SupplierColors.red,
                            side: const BorderSide(color: SupplierColors.red),
                          ),
                          onPressed: _isDeleting
                              ? null
                              : () => _confirmAndDelete(supplier),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: Text(
                            _isDeleting ? 'Menghapus...' : 'Hapus Profil',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const SupplierFooter(),
        ],
      ),
    );
  }
}
