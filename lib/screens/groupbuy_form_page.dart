import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import 'groupbuy_widgets.dart';

/// Form buat kampanye. Target kampanye selalu MOQ produk; komitmen pembuat harus di bawahnya.
/// Hasil `Navigator.pop`: kampanye yang baru dibuat.
class GroupbuyFormPage extends StatefulWidget {
  const GroupbuyFormPage({super.key});

  @override
  State<GroupbuyFormPage> createState() => _GroupbuyFormPageState();
}

class _GroupbuyFormPageState extends State<GroupbuyFormPage> {
  late final GroupbuyApi _api;
  final _formKey = GlobalKey<FormState>();
  final _qty = TextEditingController();

  late Future<List<ProductOption>> _products;
  ProductOption? _product;
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // context.read tidak boleh dipanggil di build, jadi API dibuat di sini.
    _api = GroupbuyApi(context.read<CookieRequest>());
    _products = _api.products();
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await pickDeadline(context, _deadline);
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final campaign = await _api.create(
        productId: _product!.id,
        myQty: int.parse(_qty.text.trim()),
        deadline: _deadline,
      );
      if (mounted) Navigator.pop(context, campaign);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal menghubungi server: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Kampanye')),
      body: FutureBuilder<List<ProductOption>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return MessageView(
              icon: Icons.cloud_off,
              text: 'Gagal memuat produk.\n${snapshot.error}',
              onRetry: () async => setState(() {
                _products = _api.products();
              }),
            );
          }
          return _form(snapshot.data!);
        },
      ),
    );
  }

  Widget _form(List<ProductOption> products) {
    final product = _product;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<ProductOption>(
            initialValue: product,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Produk',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in products)
                DropdownMenuItem(
                  value: p,
                  child: Text(
                    '${p.name} · ${p.supplierName}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (p) => setState(() => _product = p),
            validator: (p) => p == null ? 'Pilih produk.' : null,
          ),
          if (product != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Target kampanye = MOQ ${product.minOrder} pcs · ${formatRupiah(product.price)} per pcs',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Komitmen Anda (pcs)',
              helperText: product == null
                  ? null
                  : 'Harus kurang dari ${product.minOrder} pcs, supaya tetap patungan.',
              border: const OutlineInputBorder(),
            ),
            validator: (value) {
              final qty = int.tryParse((value ?? '').trim());
              if (qty == null || qty < 1) return 'Isi jumlah minimal 1 pcs.';
              if (product != null && qty >= product.minOrder) {
                return 'Harus kurang dari ${product.minOrder} pcs.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: const Text('Batas waktu'),
            subtitle: Text(formatDateTime(_deadline)),
            trailing: TextButton(
              onPressed: _pickDeadline,
              child: const Text('Ubah'),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Menyimpan...' : 'Buat kampanye'),
          ),
        ],
      ),
    );
  }
}
