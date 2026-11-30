import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../theme.dart';

/// Halaman form untuk membuat kebutuhan baru atau mengedit kebutuhan yang sudah ada.
class NeedFormPage extends StatefulWidget {
  final Need? need;

  const NeedFormPage({super.key, this.need});

  bool get isEdit => need != null;

  @override
  State<NeedFormPage> createState() => _NeedFormPageState();
}

class _NeedFormPageState extends State<NeedFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _packagingTypeController;
  late final TextEditingController _quantityController;
  late final TextEditingController _provinceController;
  late final TextEditingController _cityController;
  late final TextEditingController _descriptionController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final n = widget.need;
    _titleController = TextEditingController(text: n?.title ?? '');
    _packagingTypeController = TextEditingController(text: n?.packagingType ?? '');
    _quantityController = TextEditingController(text: n != null ? n.quantity.toString() : '');
    _provinceController = TextEditingController(text: n?.province ?? '');
    _cityController = TextEditingController(text: n?.city ?? '');
    _descriptionController = TextEditingController(text: n?.description ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _packagingTypeController.dispose();
    _quantityController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    final request = context.read<CookieRequest>();
    final title = _titleController.text.trim();
    final packagingType = _packagingTypeController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;
    final province = _provinceController.text.trim();
    final city = _cityController.text.trim();
    final description = _descriptionController.text.trim();

    final payload = {
      'title': title,
      'packaging_type': packagingType,
      'quantity': quantity,
      'province': province,
      'city': city,
      'description': description,
    };

    setState(() => _isLoading = true);

    try {
      final url = widget.isEdit
          ? apiUrl('/needs/api/needs/${widget.need!.id}/update/')
          : apiUrl('/needs/api/needs/create/');

      final response = await request.postJson(url, jsonEncode(payload));

      if (!mounted) return;

      if (response is Map && (response['id'] != null || response['title'] != null)) {
        _showSnackBar(
          widget.isEdit ? 'Kebutuhan berhasil diperbarui!' : 'Kebutuhan berhasil diposting!',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal menyimpan kebutuhan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Ubah Kebutuhan' : 'Buat Kebutuhan Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isEdit
                        ? 'Perbarui Spesifikasi Kebutuhan'
                        : 'Sampaikan Kebutuhan Kemasan Anda',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: WrapUpColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pemasok kemasan ramah lingkungan dapat melihat kebutuhan ini dan mengajukan penawaran.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const Divider(height: 24),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Judul Kebutuhan *',
                      hintText: 'Contoh: Butuh Paper Bag Tahan Minyak untuk Roti',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Judul kebutuhan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _packagingTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Kemasan *',
                      hintText: 'Contoh: Paper Bag Food Grade',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Jenis kemasan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Estimasi Jumlah (pcs) *',
                      hintText: 'Contoh: 1000',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.numbers),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Jumlah estimasi wajib diisi';
                      }
                      final q = int.tryParse(val.trim());
                      if (q == null || q < 1) {
                        return 'Jumlah minimal 1 pcs';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _provinceController,
                          decoration: const InputDecoration(
                            labelText: 'Provinsi *',
                            hintText: 'Contoh: Jawa Barat',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.map_outlined),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Provinsi wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _cityController,
                          decoration: const InputDecoration(
                            labelText: 'Kota / Kabupaten *',
                            hintText: 'Contoh: Bandung',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_city),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Kota/Kabupaten wajib diisi';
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
                      labelText: 'Deskripsi Detail *',
                      hintText: 'Jelaskan spesifikasi detail kemasan yang dibutuhkan...',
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
                            widget.isEdit ? 'Simpan Perubahan' : 'Posting Kebutuhan',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
