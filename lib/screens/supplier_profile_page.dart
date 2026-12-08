import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import 'suppliers_style.dart';

/// halaman buat atau ubah profil pemasok sendiri lewat `/suppliers/api/profile/`.
class SupplierProfilePage extends StatefulWidget {
  final Supplier? initialProfile;

  const SupplierProfilePage({super.key, this.initialProfile});

  @override
  State<SupplierProfilePage> createState() => _SupplierProfilePageState();
}

class _SupplierProfilePageState extends State<SupplierProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _provinceController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();

  Supplier? _profile;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isDeleting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    // isi form lebih dulu jika data awal sudah tersedia
    if (widget.initialProfile != null) {
      _profile = widget.initialProfile;
      _fillControllers(widget.initialProfile!);
      _isLoading = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMyProfile();
    });
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _descriptionController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _fillControllers(Supplier profile) {
    _businessNameController.text = profile.businessName;
    _descriptionController.text = profile.description;
    _provinceController.text = profile.province;
    _cityController.text = profile.city;
    _addressController.text = profile.address;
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

  Future<void> _loadMyProfile() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Silakan masuk sebagai Supplier untuk mengelola profil.';
        _isLoading = false;
      });
      return;
    }

    if (_profile == null) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final response = await request.get(apiUrl('/suppliers/api/profile/'));
      if (!mounted) return;

      if (response is Map && response['id'] != null) {
        final loaded = Supplier.fromJson(Map<String, dynamic>.from(response));
        setState(() {
          _profile = loaded;
          _fillControllers(loaded);
          _loadError = null;
          _isLoading = false;
        });
      } else if (response is Map && response['error'] != null) {
        final err = response['error'].toString();
        // pesan "belum dibuat" menandakan mode pembuatan profil baru
        if (err.toLowerCase().contains('belum dibuat')) {
          setState(() {
            _profile = null;
            _loadError = null;
            _isLoading = false;
          });
        } else {
          setState(() {
            _loadError = err;
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _loadError = 'Gagal memuat profil supplier.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Gagal terhubung ke server: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting || _isDeleting || !_formKey.currentState!.validate()) {
      return;
    }

    final request = context.read<CookieRequest>();
    final isCreating = _profile == null;

    setState(() => _isSubmitting = true);

    try {
      final response = await request.postJson(
        apiUrl('/suppliers/api/profile/'),
        jsonEncode({
          'business_name': _businessNameController.text.trim(),
          'description': _descriptionController.text.trim(),
          'province': _provinceController.text.trim(),
          'city': _cityController.text.trim(),
          'address': _addressController.text.trim(),
        }),
      );

      if (!mounted) return;

      if (response is Map && response['id'] != null) {
        showSupplierSnackBar(
          context,
          isCreating
              ? 'Profil supplier berhasil dibuat!'
              : 'Profil supplier berhasil diperbarui!',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        showSupplierSnackBar(
          context,
          _extractErrorMessage(response),
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showSupplierSnackBar(
        context,
        'Gagal menyimpan profil: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final profile = _profile;
    if (profile == null || _isDeleting || _isSubmitting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Profil Supplier'),
        content: Text(
          'Yakin ingin menghapus profil "${profile.businessName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SupplierColors.red),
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
        apiUrl('/suppliers/api/${profile.id}/delete/'),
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

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final isCreating = _profile == null;

    return Theme(
      data: suppliersTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: suppliersAppBar(
            context,
            username: activeUsername,
            onAfterLogin: _loadMyProfile,
          ),
          bottomNavigationBar: const SupplierNavBar(),
          body: _buildBody(isCreating),
        ),
      ),
    );
  }

  Widget _buildBody(bool isCreating) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null && _profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 48,
                color: SupplierColors.red,
              ),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loadMyProfile,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final profile = _profile;
    final busy = _isSubmitting || _isDeleting;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        const SupplierBackRow(label: 'Daftar Supplier'),
        const SizedBox(height: 6),
        Text(
          isCreating ? 'Buat Profil Supplier' : 'Kelola Profil Supplier',
          style: const TextStyle(
            fontFamily: suppliersFont,
            color: SupplierColors.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        SupplierGlowCard(
          radius: 28,
          border: 3,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SupplierFieldLabel('Nama Usaha *'),
                TextFormField(
                  key: const ValueKey('field_business_name'),
                  controller: _businessNameController,
                  enabled: !busy,
                  decoration: supplierFieldDecoration(
                    hint: 'Contoh: Eco Pack Jaya',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) => _requiredValidator(v, 'Nama Usaha'),
                ),
                const SizedBox(height: 10),
                const SupplierFieldLabel('Deskripsi Usaha *'),
                TextFormField(
                  key: const ValueKey('field_description'),
                  controller: _descriptionController,
                  enabled: !busy,
                  maxLines: 3,
                  decoration: supplierFieldDecoration(
                    hint: 'Pemasok kardus dan kertas daur ulang.',
                    multiline: true,
                  ),
                  validator: (v) => _requiredValidator(v, 'Deskripsi Usaha'),
                ),
                const SizedBox(height: 10),
                const SupplierFieldLabel('Provinsi *'),
                TextFormField(
                  key: const ValueKey('field_province'),
                  controller: _provinceController,
                  enabled: !busy,
                  decoration: supplierFieldDecoration(
                    hint: 'Contoh: Jawa Barat',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) => _requiredValidator(v, 'Provinsi'),
                ),
                const SizedBox(height: 10),
                const SupplierFieldLabel('Kota / Kabupaten *'),
                TextFormField(
                  key: const ValueKey('field_city'),
                  controller: _cityController,
                  enabled: !busy,
                  decoration: supplierFieldDecoration(hint: 'Contoh: Bandung'),
                  textInputAction: TextInputAction.next,
                  validator: (v) => _requiredValidator(v, 'Kota / Kabupaten'),
                ),
                const SizedBox(height: 10),
                const SupplierFieldLabel('Alamat Lengkap *'),
                TextFormField(
                  key: const ValueKey('field_address'),
                  controller: _addressController,
                  enabled: !busy,
                  maxLines: 3,
                  decoration: supplierFieldDecoration(
                    hint: 'Jl. Suci No 10',
                    multiline: true,
                  ),
                  validator: (v) => _requiredValidator(v, 'Alamat Lengkap'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'Status verifikasi:',
                      style: TextStyle(
                        fontFamily: suppliersFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: SupplierColors.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SupplierVerifiedBadge(
                      isVerified: profile?.isVerified ?? false,
                      label: (profile?.isVerified ?? false)
                          ? 'Terverifikasi'
                          : 'Belum Verifikasi',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: busy ? null : _handleSubmit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isCreating ? 'Buat Profil' : 'Simpan Profil'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: busy ? null : () => Navigator.maybePop(context),
                  child: const Text('Batal'),
                ),
                if (!isCreating) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SupplierColors.red,
                      side: const BorderSide(color: SupplierColors.red),
                    ),
                    onPressed: busy ? null : _confirmAndDelete,
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: Text(_isDeleting ? 'Menghapus...' : 'Hapus Profil'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const SupplierFooter(),
      ],
    );
  }
}
