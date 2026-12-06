import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../theme.dart';

/// halaman buat atau ubah profil pemasok sendiri lewat /suppliers/api/profile/.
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
          _loadError = 'Gagal memuat profil pemasok.';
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
        _showSnackBar(
          isCreating
              ? 'Profil pemasok berhasil dibuat!'
              : 'Profil pemasok berhasil diperbarui!',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal menyimpan profil: $e', isError: true);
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
        title: const Text('Hapus Profil Pemasok'),
        content: Text(
          'Yakin ingin menghapus profil "${profile.businessName}"?',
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
        apiUrl('/suppliers/api/${profile.id}/delete/'),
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

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isCreating = _profile == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isCreating ? 'Buat Profil Pemasok' : 'Kelola Profil Pemasok'),
      ),
      body: _buildBody(isCreating),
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
              Icon(Icons.lock_outline, size: 48, color: Colors.red.shade600),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: profile != null && profile.isVerified
                  ? WrapUpColors.lime
                  : WrapUpColors.navy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  profile == null
                      ? Icons.add_business_outlined
                      : (profile.isVerified
                          ? Icons.verified_outlined
                          : Icons.hourglass_bottom_outlined),
                  color: profile != null && profile.isVerified
                      ? WrapUpColors.navy
                      : Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    profile == null
                        ? 'Lengkapi profil usaha agar tampil di daftar pemasok.'
                        : (profile.isVerified
                            ? 'Status: Terverifikasi oleh Admin'
                            : 'Status: Menunggu verifikasi admin'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: profile != null && profile.isVerified
                          ? WrapUpColors.navy
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _businessNameController,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Nama Usaha *',
                        hintText: 'Contoh: Kraft Nusantara',
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) => _requiredValidator(v, 'Nama Usaha'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      enabled: !busy,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Usaha *',
                        hintText: 'Ceritakan jenis kemasan yang Anda produksi...',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          _requiredValidator(v, 'Deskripsi Usaha'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _provinceController,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Provinsi *',
                        hintText: 'Contoh: Jawa Barat',
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) => _requiredValidator(v, 'Provinsi'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cityController,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Kota / Kabupaten *',
                        hintText: 'Contoh: Bekasi',
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          _requiredValidator(v, 'Kota / Kabupaten'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _addressController,
                      enabled: !busy,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Lengkap *',
                        hintText: 'Nama jalan, nomor, kecamatan...',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => _requiredValidator(v, 'Alamat Lengkap'),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: WrapUpColors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: busy ? null : _handleSubmit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isCreating ? 'Buat Profil' : 'Simpan Profil',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    if (!isCreating) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: busy ? null : _confirmAndDelete,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(
                          _isDeleting ? 'Menghapus...' : 'Hapus Profil',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
