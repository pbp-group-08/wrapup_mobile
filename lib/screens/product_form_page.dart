import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_sheets.dart';
import 'catalog_style.dart';

/// Halaman form untuk menambah produk baru atau mengubah produk milik supplier.
class ProductFormPage extends StatefulWidget {
  final Product? product;

  const ProductFormPage({super.key, this.product});

  bool get isEdit => product != null;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _minOrderController;
  late final TextEditingController _descriptionController;

  late MaterialOption _selectedMaterial;
  late List<MaterialOption> _materialOptions;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    _materialOptions = List<MaterialOption>.from(MaterialOption.defaults);
    if (p != null) {
      final existingIndex =
          _materialOptions.indexWhere((m) => m.id == p.materialId);
      if (existingIndex >= 0) {
        _selectedMaterial = _materialOptions[existingIndex];
      } else {
        final custom = MaterialOption(
          id: p.materialId,
          name: p.materialName.isNotEmpty
              ? p.materialName
              : 'Material #${p.materialId}',
        );
        _materialOptions.insert(0, custom);
        _selectedMaterial = custom;
      }
    } else {
      _selectedMaterial = _materialOptions.first;
    }

    _nameController = TextEditingController(text: p?.name ?? '');
    _priceController = TextEditingController(
      text: p != null ? p.price.round().toString() : '',
    );
    _minOrderController = TextEditingController(
      text: p != null ? p.minOrder.toString() : '',
    );
    _descriptionController = TextEditingController(text: p?.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _minOrderController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
            messages.add('${entry.key}: ${value.first}');
          } else if (value != null) {
            messages.add('${entry.key}: $value');
          }
        }
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    final request = context.read<CookieRequest>();
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    final minOrder = int.tryParse(_minOrderController.text.trim()) ?? 1;
    final description = _descriptionController.text.trim();

    final payload = {
      'name': name,
      'material_id': _selectedMaterial.id,
      'material_name': _selectedMaterial.name,
      'price': price,
      'min_order': minOrder,
      'description': description,
    };

    setState(() => _isLoading = true);

    try {
      final url = widget.isEdit
          ? apiUrl('/catalog/api/products/${widget.product!.id}/update/')
          : apiUrl('/catalog/api/products/create/');

      final response = await request.postJson(url, jsonEncode(payload));
      if (!mounted) return;

      if (response is Map &&
          (response['id'] != null || response['name'] != null)) {
        showCatalogSnackBar(
          context,
          widget.isEdit
              ? 'Produk berhasil diperbarui!'
              : 'Produk berhasil ditambahkan ke katalog!',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        showCatalogSnackBar(
          context,
          _extractErrorMessage(response),
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showCatalogSnackBar(
        context,
        'Gagal menyimpan produk: $e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;

    return Theme(
      data: catalogTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: catalogAppBar(context, username: activeUsername),
          drawer: const AppDrawer(),
          bottomNavigationBar: const CatalogNavBar(),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                const CatalogBackRow(label: 'Katalog'),
                Text(
                  widget.isEdit ? 'Ubah Produk' : 'Tambah Produk',
                  style: const TextStyle(
                    fontFamily: catalogFont,
                    color: CatalogColors.ink,
                    fontSize: 22,
                    letterSpacing: -0.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                CatalogGlowCard(
                  radius: 26,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CatalogFieldLabel('Nama Produk *'),
                      TextFormField(
                        controller: _nameController,
                        decoration: catalogFieldDecoration(
                          hint: 'Contoh: Besek Bambu Premium',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Nama produk wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const CatalogFieldLabel('Material Kemasan *'),
                      FormField<MaterialOption>(
                        initialValue: _selectedMaterial,
                        builder: (field) => InkWell(
                          key: const ValueKey('material-field'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            FocusScope.of(context).unfocus();
                            final picked =
                                await showPickerSheet<MaterialOption>(
                              context,
                              title: 'Pilih Material Kemasan',
                              options: _materialOptions,
                              selected: _selectedMaterial,
                              labelOf: (m) => m.name,
                            );
                            if (picked == null || !mounted) return;
                            setState(() => _selectedMaterial = picked);
                            field.didChange(picked);
                          },
                          child: InputDecorator(
                            decoration: catalogFieldDecoration(
                              hint: 'Pilih material',
                              suffixIcon: const Icon(
                                Icons.unfold_more,
                                size: 20,
                              ),
                            ).copyWith(errorText: field.errorText),
                            child: Text(
                              _selectedMaterial.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const CatalogFieldLabel('Harga (Rp) *'),
                      TextFormField(
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        decoration: catalogFieldDecoration(
                          hint: 'Contoh: 1200',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Harga wajib diisi';
                          }
                          final p = double.tryParse(val.trim());
                          if (p == null || p <= 0) {
                            return 'Harga harus > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const CatalogFieldLabel('Min. Order (MOQ) *'),
                      TextFormField(
                        controller: _minOrderController,
                        keyboardType: TextInputType.number,
                        decoration: catalogFieldDecoration(
                          hint: 'Contoh: 100',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'MOQ wajib diisi';
                          }
                          final m = int.tryParse(val.trim());
                          if (m == null || m < 1) {
                            return 'Minimal 1 pcs';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const CatalogFieldLabel('Deskripsi Produk *'),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: catalogFieldDecoration(
                          hint: 'Jelaskan ukuran dan kegunaan...',
                          multiline: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Deskripsi wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _isLoading ? null : _handleSubmit,
                        child: _isLoading
                            ? const LoadingDots(color: Colors.white)
                            : const Text('Simpan Produk'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: CatalogFooter(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
