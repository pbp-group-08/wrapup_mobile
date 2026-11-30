import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../theme.dart';
import 'groupbuy_widgets.dart';

/// Detail kampanye: peserta, gabung / ubah jumlah, batal komitmen, ubah deadline, hapus.
///
/// Aturan bisnisnya ditegakkan server; halaman ini hanya menyembunyikan tombol yang
/// jelas tidak berlaku dan menampilkan pesan error dari server apa adanya.
class GroupbuyDetailPage extends StatefulWidget {
  final int campaignId;

  const GroupbuyDetailPage({super.key, required this.campaignId});

  @override
  State<GroupbuyDetailPage> createState() => _GroupbuyDetailPageState();
}

class _GroupbuyDetailPageState extends State<GroupbuyDetailPage> {
  late final GroupbuyApi _api = GroupbuyApi(context.read<CookieRequest>());

  Campaign? _campaign;
  CurrentUser? _user;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait([
        _api.campaign(widget.campaignId),
        _api.currentUser(),
      ]);
      if (!mounted) return;
      setState(() {
        _campaign = results[0] as Campaign;
        _user = results[1] as CurrentUser?;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  /// Jalankan aksi ke server; tampilkan pesan sukses atau pesan error dari server.
  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMessage(context, success);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal menghubungi server: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join(Campaign c, Participant? mine) async {
    final isCreator = c.creator == _user?.username;
    final ownQty = mine?.qty ?? 0;
    var maxQty = c.remainingQty + ownQty;
    if (isCreator) maxQty = maxQty.clamp(0, c.targetQty - 1);
    final qty = await askQuantity(
      context,
      title: mine == null ? 'Gabung kampanye' : 'Ubah jumlah komitmen',
      hint: 'Maksimal $maxQty pcs',
      initial: mine?.qty,
    );
    if (qty == null || !mounted) return;
    await _run(
      () async {
        final updated = await _api.join(c.id, qty);
        if (mounted) setState(() => _campaign = updated);
      },
      mine == null
          ? 'Berhasil bergabung ($qty pcs).'
          : 'Komitmen diubah menjadi $qty pcs.',
    );
  }

  Future<void> _cancel(Campaign c, Participant mine) async {
    final isCreator = c.creator == _user?.username;
    final ok = await confirm(
      context,
      'Batalkan komitmen?',
      isCreator
          ? 'Anda pembuat kampanye ini. Membatalkan komitmen juga membatalkan kampanyenya.'
          : 'Komitmen ${mine.qty} pcs Anda akan dihapus.',
    );
    if (!ok || !mounted) return;
    await _run(() async {
      final updated = await _api.cancelCommitment(mine.id);
      if (!mounted) return;
      if (updated == null) {
        Navigator.pop(context);
      } else {
        setState(() => _campaign = updated);
      }
    }, 'Komitmen dibatalkan.');
  }

  Future<void> _editDeadline(Campaign c) async {
    final deadline = await pickDeadline(context, c.deadline);
    if (deadline == null || !mounted) return;
    await _run(() async {
      final updated = await _api.updateDeadline(c.id, deadline);
      if (mounted) setState(() => _campaign = updated);
    }, 'Batas waktu diubah.');
  }

  Future<void> _delete(Campaign c) async {
    final ok = await confirm(
      context,
      'Hapus kampanye?',
      'Kampanye dan semua komitmennya akan dihapus.',
    );
    if (!ok || !mounted) return;
    await _run(() async {
      await _api.delete(c.id);
      if (mounted) Navigator.pop(context);
    }, 'Kampanye dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final c = _campaign;
    return Scaffold(
      appBar: AppBar(title: Text(c?.productName ?? 'Detail Kampanye')),
      body: _error != null
          ? MessageView(
              icon: Icons.cloud_off,
              text: 'Gagal memuat kampanye.\n$_error',
              onRetry: _load,
            )
          : c == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _summary(c),
                  const SizedBox(height: 12),
                  _actions(c),
                  const SizedBox(height: 12),
                  _participants(c),
                ],
              ),
            ),
    );
  }

  Widget _summary(Campaign c) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodySmall)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.productName,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StatusBadge(campaign: c),
              ],
            ),
            Text(c.supplierName, style: textTheme.bodySmall),
            const SizedBox(height: 16),
            CampaignProgress(campaign: c),
            const SizedBox(height: 12),
            row('Harga per pcs', formatRupiah(c.unitPrice)),
            row('Target (MOQ)', '${c.targetQty} pcs'),
            row('Sisa kuota', '${c.remainingQty} pcs'),
            row('Batas waktu', formatDateTime(c.deadline)),
            row('Pembuat', c.creator),
          ],
        ),
      ),
    );
  }

  Widget _actions(Campaign c) {
    final user = _user;
    if (user == null) {
      return const _Note('Masuk sebagai UMKM untuk bergabung ke kampanye ini.');
    }
    if (!c.isOpen) {
      return _Note(
        'Kampanye ini sudah ${c.statusLabel.toLowerCase()}, komitmen tidak bisa diubah lagi.',
      );
    }
    if (!user.isUmkm) {
      return const _Note(
        'Hanya akun UMKM yang bisa bergabung ke kampanye patungan.',
      );
    }
    final mine = c.commitmentOf(user.username);
    final isCreator = c.creator == user.username;
    // Sama dengan web: setelah ada UMKM lain yang berkomitmen, pembuat tidak bisa lagi
    // membatalkan komitmennya, mengubah batas waktu, atau menghapus kampanye.
    final othersJoined = c.participants.any((p) => p.username != c.creator);
    final creatorLocked = isCreator && othersJoined;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _busy ? null : () => _join(c, mine),
          icon: Icon(mine == null ? Icons.group_add : Icons.edit),
          label: Text(
            mine == null ? 'Gabung' : 'Ubah jumlah (${mine.qty} pcs)',
          ),
        ),
        if (mine != null && !creatorLocked)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _cancel(c, mine),
            icon: const Icon(Icons.close),
            label: const Text('Batalkan komitmen'),
          ),
        if (creatorLocked)
          const _Note(
            'Sudah ada UMKM lain yang bergabung, jadi batas waktu tidak bisa diubah '
            'dan kampanye tidak bisa dibatalkan.',
          ),
        if (isCreator && !creatorLocked) ...[
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _editDeadline(c),
            icon: const Icon(Icons.schedule),
            label: const Text('Ubah batas waktu'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _delete(c),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus kampanye'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
            ),
          ),
        ],
      ],
    );
  }

  /// "Pembuat", "Anda", atau keduanya; null kalau tidak ada label (tanpa baris kosong).
  Widget? _participantLabel(Campaign c, Participant p) {
    final labels = [
      if (p.username == c.creator) 'Pembuat',
      if (p.username == _user?.username) 'Anda',
    ];
    return labels.isEmpty ? null : Text(labels.join(' · '));
  }

  Widget _participants(Campaign c) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Peserta (${c.participants.length})',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (c.participants.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada peserta.'),
              ),
            for (final p in c.participants)
              ListTile(
                dense: true,
                leading: const Icon(
                  Icons.storefront_outlined,
                  color: WrapUpColors.green,
                ),
                title: Text(p.username),
                subtitle: _participantLabel(c, p),
                trailing: Text(
                  '${p.qty} pcs',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WrapUpColors.lime.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}
