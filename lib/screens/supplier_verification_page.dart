import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/supplier.dart';
import '../widgets/wrapup_sheets.dart';
import 'supplier_detail_page.dart';
import 'suppliers_style.dart';

/// Halaman admin untuk memberi atau mencabut tanda terverifikasi supplier.
/// Memuat semua supplier, termasuk yang profilnya belum lengkap.
class SupplierVerificationPage extends StatefulWidget {
  const SupplierVerificationPage({super.key});

  @override
  State<SupplierVerificationPage> createState() =>
      _SupplierVerificationPageState();
}

class _SupplierVerificationPageState extends State<SupplierVerificationPage> {
  late final CookieRequest _request = context.read<CookieRequest>();

  List<Supplier>? _suppliers;
  String? _error;
  bool? _verified; // null = semua
  int? _savingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Supplier>? suppliers;
    String? error;
    try {
      final response = await _request.get(apiUrl('/suppliers/api/?all=1'));
      if (response is Map && response['results'] is List) {
        suppliers = [
          for (final item in response['results'] as List)
            Supplier.fromJson(Map<String, dynamic>.from(item as Map)),
        ];
      } else {
        error = (response is Map ? response['error'] : null)?.toString();
        error ??= 'Balasan server tidak sesuai.';
      }
    } catch (e) {
      error = '$e';
    }
    if (!mounted) return;
    setState(() {
      _suppliers = suppliers ?? _suppliers;
      _error = error;
    });
  }

  Future<void> _setVerified(Supplier supplier, bool value) async {
    if (_savingId != null) return;
    if (!value) {
      final ok = await showConfirmSheet(
        context,
        title: 'Cabut verifikasi?',
        message:
            '${supplier.businessName} tidak lagi tampil sebagai supplier terverifikasi.',
        confirmLabel: 'Cabut verifikasi',
        cancelLabel: 'Batal',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _savingId = supplier.id);
    String? error;
    try {
      final response = await _request.postJson(
        apiUrl('/suppliers/api/${supplier.id}/verify/'),
        jsonEncode({'is_verified': value}),
      );
      if (response is! Map || response['id'] == null) {
        error = (response is Map ? response['error'] : null)?.toString();
        error ??= 'Status verifikasi gagal disimpan.';
      }
    } catch (e) {
      error = 'Gagal terhubung ke server: $e';
    }
    if (!mounted) return;
    setState(() => _savingId = null);
    showSupplierSnackBar(
      context,
      error ??
          (value
              ? '${supplier.businessName} sudah terverifikasi.'
              : 'Verifikasi ${supplier.businessName} dicabut.'),
      isError: error != null,
    );
    if (error == null) await _load();
  }

  Future<void> _openDetail(Supplier supplier) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierDetailPage(
          supplierId: supplier.id,
          initialSupplier: supplier,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: suppliersTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: suppliersAppBar(
            context,
            username: _request.loggedIn
                ? _request.jsonData['username']?.toString()
                : null,
          ),
          body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                SupplierBackRow(
                  label: 'Menu Admin',
                  onTap: () => Navigator.pop(context),
                ),
                const Text(
                  'Verifikasi Supplier',
                  style: TextStyle(
                    fontFamily: suppliersFont,
                    color: SupplierColors.ink,
                    fontSize: 24,
                    letterSpacing: -0.7,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, value) in const [
                      ('Semua', null),
                      ('Belum terverifikasi', false),
                      ('Terverifikasi', true),
                    ])
                      SupplierChip(
                        label: label,
                        selected: _verified == value,
                        onTap: () => setState(() => _verified = value),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                ..._content(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    final all = _suppliers;
    if (all == null && _error == null) return const [SkeletonCards()];
    if (all == null) {
      return [
        Text('Gagal memuat supplier.\n$_error', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _load, child: const Text('Coba lagi')),
      ];
    }
    final shown = [
      for (final s in all)
        if (_verified == null || s.isVerified == _verified) s,
    ];
    if (shown.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Text(
            'Tidak ada supplier di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: SupplierColors.muted),
          ),
        ),
      ];
    }
    return [
      for (final supplier in shown)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _SupplierTile(
            supplier: supplier,
            saving: _savingId == supplier.id,
            onTap: () => _openDetail(supplier),
            onChange: () => _setVerified(supplier, !supplier.isVerified),
          ),
        ),
    ];
  }
}

class _SupplierTile extends StatelessWidget {
  final Supplier supplier;
  final bool saving;
  final VoidCallback onTap;
  final VoidCallback onChange;

  const _SupplierTile({
    required this.supplier,
    required this.saving,
    required this.onTap,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(
      fontFamily: suppliersFont,
      color: SupplierColors.muted,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );
    final verified = supplier.isVerified;
    final label = Text(
      saving
          ? 'Menyimpan...'
          : verified
          ? 'Cabut Verifikasi'
          : 'Verifikasi',
    );
    return SupplierGlowCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  supplier.businessName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: suppliersFont,
                    color: SupplierColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SupplierVerifiedBadge(
                isVerified: verified,
                label: verified ? 'Terverifikasi' : 'Belum Verifikasi',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${supplier.username} · ${supplier.locationLabel}',
            style: small,
          ),
          if (!supplier.isComplete) ...[
            const SizedBox(height: 4),
            Text(
              'Profil belum lengkap',
              style: small.copyWith(color: const Color(0xFFB42318)),
            ),
          ],
          const SizedBox(height: 12),
          if (verified)
            OutlinedButton(onPressed: saving ? null : onChange, child: label)
          else
            FilledButton(onPressed: saving ? null : onChange, child: label),
        ],
      ),
    );
  }
}
