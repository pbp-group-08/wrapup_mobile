import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/product.dart';
import '../theme.dart';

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
        _showSnackBar(
          widget.isEdit
              ? 'Produk berhasil diperbarui!'
              : 'Produk berhasil ditambahkan ke katalog!',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menyimpan produk: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Ubah Produk' : 'Tambah Produk Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isEdit
                        ? 'Perbarui Informasi Produk'
                        : 'Tambahkan Produk Kemasan',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: WrapUpColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Produk akan langsung tampil di katalog dan dapat dipilih untuk kampanye patungan UMKM.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const Divider(height: 24),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk *',
                      hintText: 'Contoh: Besek Bambu Premium',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama produk wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<MaterialOption>(
                    initialValue: _selectedMaterial,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Material Kemasan *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.eco_outlined),
                    ),
                    items: _materialOptions
                        .map(
                          (mat) => DropdownMenuItem<MaterialOption>(
                            value: mat,
                            child: Text(
                              mat.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedMaterial = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga (Rp) *',
                            hintText: 'Contoh: 1200',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.payments_outlined),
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
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _minOrderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min. Order (MOQ) *',
                            hintText: 'Contoh: 100',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.numbers),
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Produk *',
                      hintText: 'Jelaskan ukuran, ketahanan, dan kegunaan kemasan...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Deskripsi wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: WrapUpColors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isLoading ? null : _handleSubmit,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}