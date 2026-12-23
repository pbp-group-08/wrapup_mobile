import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../widgets/wrapup_sheets.dart';
import 'groupbuy_widgets.dart';

/// Form buat kampanye. Target kampanye selalu MOQ produk; komitmen pembuat harus di bawahnya.
/// Hasil `Navigator.pop`: kampanye yang baru dibuat.
class GroupbuyFormPage extends StatefulWidget {
  /// Produk yang langsung terpilih, misalnya dari detail katalog.
  final int? initialProductId;

  const GroupbuyFormPage({super.key, this.initialProductId});

  @override
  State<GroupbuyFormPage> createState() => _GroupbuyFormPageState();
}

class _GroupbuyFormPageState extends State<GroupbuyFormPage> {
  late final GroupbuyApi _api;
  final _formKey = GlobalKey<FormState>();
  final _qty = TextEditingController();

  late Future<List<ProductOption>> _products;
  ProductOption? _product;
  // Bawaan seminggu lagi, jam 23.59.
  DateTime _deadline = () {
    final d = DateTime.now().add(const Duration(days: 7));
    return DateTime(d.year, d.month, d.day, 23, 59);
  }();
  bool _saving = false;
  String? _username;

  @override
  void initState() {
    super.initState();
    // context.read tidak boleh dipanggil di build, jadi API dibuat di sini.
    _api = GroupbuyApi(context.read<CookieRequest>());
    _products = _loadProducts();
    _api
        .currentUser()
        .then((user) {
          if (mounted) setState(() => _username = user?.username);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<List<ProductOption>> _loadProducts() async {
    final products = await _api.products();
    for (final product in products) {
      if (product.id == widget.initialProductId) _product ??= product;
    }
    return products;
  }

  Future<void> _pickDeadline() async {
    final picked = await pickDeadline(context, _deadline);
    if (picked != null && mounted) setState(() => _deadline = picked);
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
      if (mounted) showMessage(context, e.message, isError: true);
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Gagal menghubungi server: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: groupbuyTheme(context),
      child: Scaffold(
        appBar: groupbuyAppBar(
          context,
          username: _username,
          loaded: _username != null,
        ),
        bottomNavigationBar: const GroupbuyNavBar(),
        body: FutureBuilder<List<ProductOption>>(
          future: _products,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SingleChildScrollView(child: SkeletonCards(count: 1));
            }
            if (snapshot.hasError) {
              return MessageView(
                icon: Icons.cloud_off,
                text: 'Gagal memuat produk.\n${snapshot.error}',
                onRetry: () async => setState(() {
                  _products = _loadProducts();
                }),
              );
            }
            return _form(snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _form(List<ProductOption> products) {
    final product = _product;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: GroupbuyColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const GroupbuyBackRow(),
          const Text(
            'Buat Kampanye Patungan',
            style: TextStyle(
              color: GroupbuyColors.ink,
              fontSize: 24,
              letterSpacing: -0.7,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih produk, jumlah komitmen, dan batas waktu patungan',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          GlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label('Produk'),
                FormField<ProductOption>(
                  validator: (_) => _product == null ? 'Pilih produk.' : null,
                  builder: (field) => InkWell(
                    key: const ValueKey('product-field'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () async {
                      FocusScope.of(context).unfocus();
                      final picked = await showPickerSheet<ProductOption>(
                        context,
                        title: 'Pilih produk',
                        options: products,
                        selected: _product,
                        labelOf: (p) => p.name,
                        subtitleOf: (p) =>
                            '${p.supplierName} · ${formatRupiah(p.price)} / pcs · MOQ ${p.minOrder}',
                      );
                      if (picked == null || !mounted) return;
                      setState(() => _product = picked);
                      field.didChange(picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        errorText: field.errorText,
                        suffixIcon: const Icon(Icons.unfold_more),
                      ),
                      child: Text(
                        product == null
                            ? '----'
                            : '${product.name} · ${product.supplierName}',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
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
                label('Komitmen Anda (pcs)'),
                TextFormField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'XXXX',
                    suffixIcon: QtyStepper(controller: _qty),
                    helperMaxLines: 2,
                    helperText: product == null
                        ? null
                        : 'Harus kurang dari ${product.minOrder} pcs, supaya tetap patungan.',
                  ),
                  validator: (value) {
                    final qty = int.tryParse((value ?? '').trim());
                    if (qty == null || qty < 1) {
                      return 'Isi jumlah minimal 1 pcs.';
                    }
                    if (product != null && qty >= product.minOrder) {
                      return 'Harus kurang dari ${product.minOrder} pcs.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                label('Batas Waktu'),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _pickDeadline,
                  child: InputDecorator(
                    decoration: const InputDecoration(),
                    child: Text(
                      formatDateTime(_deadline),
                      style: const TextStyle(color: Color(0xFF2A6E9E)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(elevation: 3),
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const LoadingDots()
                      : const Text('Buat Kampanye'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const GroupbuyFooter(),
        ],
      ),
    );
  }
}
