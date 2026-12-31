import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../services/regions.dart';
import '../widgets/app_drawer.dart';
import '../widgets/need_ui.dart';
import '../widgets/wrapup_sheets.dart';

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

  // Pilihan wilayah: null = masih dimuat, kosong = gagal dimuat (diisi manual).
  List<Region>? _provinces;
  List<Region>? _cities = const [];
  String? _provinceCode;

  @override
  void initState() {
    super.initState();
    final n = widget.need;
    _titleController = TextEditingController(text: n?.title ?? '');
    _packagingTypeController =
        TextEditingController(text: n?.packagingType ?? '');
    _quantityController =
        TextEditingController(text: n != null ? n.quantity.toString() : '');
    _provinceController = TextEditingController(text: n?.province ?? '');
    _cityController = TextEditingController(text: n?.city ?? '');
    _descriptionController = TextEditingController(text: n?.description ?? '');
    _loadProvinces();
  }

  Future<void> _loadProvinces() async {
    final provinces = await fetchProvinces(context.read<CookieRequest>());
    if (!mounted) return;
    setState(() => _provinces = provinces);
    // Mode edit: siapkan pilihan kota untuk provinsi yang sudah tersimpan.
    for (final province in provinces) {
      if (province.name == _provinceController.text) {
        await _loadCities(province.code);
      }
    }
  }

  Future<void> _loadCities(String provinceCode) async {
    setState(() {
      _provinceCode = provinceCode;
      _cities = null;
    });
    final cities = await fetchCities(
      context.read<CookieRequest>(),
      provinceCode,
    );
    // Provinsi bisa sudah diganti lagi selagi menunggu.
    if (!mounted || _provinceCode != provinceCode) return;
    setState(() => _cities = cities);
  }

  Future<Region?> _pickRegion(
    String title,
    List<Region> options,
    TextEditingController controller,
  ) {
    FocusScope.of(context).unfocus();
    return showPickerSheet<Region>(
      context,
      title: title,
      options: options,
      labelOf: (region) => region.name,
      selected: options.where((r) => r.name == controller.text).firstOrNull,
    );
  }

  Future<void> _pickProvince() async {
    final provinces = _provinces;
    if (provinces == null) return;
    final picked = await _pickRegion(
      'Pilih provinsi',
      provinces,
      _provinceController,
    );
    if (picked == null || !mounted) return;
    if (picked.name != _provinceController.text) {
      _provinceController.text = picked.name;
      _cityController.clear();
    }
    if (picked.code != _provinceCode) await _loadCities(picked.code);
  }

  Future<void> _pickCity() async {
    if (_provinceCode == null) {
      showNeedSnackBar(context, 'Pilih provinsi dulu.', isError: true);
      return;
    }
    final cities = _cities;
    if (cities == null) return;
    final picked = await _pickRegion(
      'Pilih kota / kabupaten',
      cities,
      _cityController,
    );
    if (picked != null && mounted) _cityController.text = picked.name;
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

      if (response is Map &&
          (response['id'] != null || response['title'] != null)) {
        showNeedSnackBar(
          context,
          widget.isEdit
              ? 'Kebutuhan berhasil diperbarui.'
              : 'Kebutuhan berhasil diposting.',
          isError: false,
        );
        Navigator.pop(context, true);
      } else {
        showNeedSnackBar(
          context,
          _extractErrorMessage(response),
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        showNeedSnackBar(
          context,
          'Gagal menyimpan kebutuhan: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildLabeledField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    VoidCallback? onPick,
  }) {
    final radius = BorderRadius.circular(maxLines > 1 ? 18 : 999);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          softWrap: true,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: NeedUiColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          // Dengan onPick, isian dipilih dari daftar, bukan diketik.
          readOnly: onPick != null,
          onTap: onPick,
          style: const TextStyle(fontSize: 13, color: NeedUiColors.ink),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: onPick == null
                ? null
                : const Icon(
                    Icons.unfold_more,
                    size: 20,
                    color: NeedUiColors.ink,
                  ),
            hintStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: NeedUiColors.muted,
            ),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: maxLines > 1 ? 12 : 11,
            ),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: NeedUiColors.ink, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: NeedUiColors.ink, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: NeedUiColors.ink, width: 1.5),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final username = request.loggedIn
        ? request.jsonData['username']?.toString() ?? ''
        : null;
    final provinces = _provinces;
    final cities = _cities;
    final typeProvince = provinces != null && provinces.isEmpty;
    final typeCity =
        typeProvince ||
        (_provinceCode != null && cities != null && cities.isEmpty);
    final pageTitle = widget.isEdit ? 'Edit Kebutuhan' : 'Posting Kebutuhan';

    return Theme(
      data: needTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: needAppBar(
            context,
            username: username,
            onAfterLogin: () => setState(() {}),
          ),
          drawer: const AppDrawer(),
          bottomNavigationBar: const NeedNavBar(),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NeedBackRow(label: 'Papan Kebutuhan'),
                const SizedBox(height: 4),
                Text(
                  pageTitle,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: NeedUiColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                NeedStyledCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildLabeledField(
                          label: 'Judul Kebutuhan *',
                          controller: _titleController,
                          hint: 'Contoh: Butuh Paper Bag Tahan Minyak untuk Roti',
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Judul kebutuhan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          label: 'Jenis Kemasan *',
                          controller: _packagingTypeController,
                          hint: 'Contoh: Paper Bag Food Grade',
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Jenis kemasan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          label: 'Estimasi Jumlah (pcs) *',
                          controller: _quantityController,
                          hint: 'Contoh: 1000',
                          keyboardType: TextInputType.number,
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
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          label: 'Provinsi *',
                          controller: _provinceController,
                          hint: provinces == null
                              ? 'Memuat provinsi...'
                              : typeProvince
                              ? 'Contoh: Jawa Barat'
                              : 'Pilih provinsi',
                          onPick: typeProvince ? null : _pickProvince,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Provinsi wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          label: 'Kota / Kabupaten *',
                          controller: _cityController,
                          hint: cities == null
                              ? 'Memuat kota / kabupaten...'
                              : typeCity
                              ? 'Contoh: Bandung'
                              : 'Pilih kota / kabupaten',
                          onPick: typeCity ? null : _pickCity,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Kota/Kabupaten wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          label: 'Deskripsi Detail *',
                          controller: _descriptionController,
                          hint:
                              'Jelaskan spesifikasi detail kemasan yang dibutuhkan...',
                          maxLines: 4,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Deskripsi wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        NeedPillButton(
                          label: widget.isEdit
                              ? 'Simpan Perubahan'
                              : 'Simpan Kebutuhan',
                          variant: NeedButtonVariant.dark,
                          isLoading: _isLoading,
                          onPressed: _handleSubmit,
                        ),
                        const SizedBox(height: 10),
                        NeedPillButton(
                          label: 'Batal',
                          variant: NeedButtonVariant.outline,
                          onPressed:
                              _isLoading ? null : () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
