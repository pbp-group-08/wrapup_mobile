import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/campaign.dart';
import '../services/groupbuy_api.dart';
import '../widgets/wrapup_sheets.dart';
import 'groupbuy_widgets.dart';
import 'login_page.dart';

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
  final _qty = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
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
      if (mounted) showMessage(context, e.message, isError: true);
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Gagal menghubungi server: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join(Campaign c, Participant? mine) async {
    final isCreator = c.creator == _user?.username;
    final ownQty = mine?.qty ?? 0;
    var maxQty = c.remainingQty + ownQty;
    if (isCreator) maxQty = maxQty.clamp(0, c.targetQty - 1);
    final qty = int.tryParse(_qty.text.trim());
    if (qty == null || qty < 1) {
      showMessage(
        context,
        maxQty < 1
            ? 'Kuota kampanye sudah penuh.'
            : 'Isi jumlah antara 1 dan $maxQty pcs.',
        isError: true,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await _run(
      () async {
        final updated = await _api.join(c.id, qty);
        if (!mounted) return;
        _qty.clear();
        setState(() => _campaign = updated);
      },
      mine == null
          ? 'Berhasil bergabung ($qty pcs).'
          : 'Komitmen diubah menjadi $qty pcs.',
    );
  }

  Future<void> _cancel(Campaign c, Participant mine) async {
    final isCreator = c.creator == _user?.username;
    final ok = await showConfirmSheet(
      context,
      title: isCreator ? 'Batalkan kampanye ini?' : 'Batalkan komitmen?',
      message: isCreator
          ? 'Anda pembuat kampanye ini. Membatalkan komitmen juga membatalkan kampanyenya.'
          : 'Komitmen ${mine.qty} pcs Anda akan dihapus.',
      confirmLabel: isCreator ? 'Batalkan kampanye' : 'Batalkan komitmen',
      cancelLabel: 'Tetap lanjut',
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

  Future<void> _login() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (mounted) _load();
  }

  Future<void> _delete(Campaign c, {bool asAdmin = false}) async {
    final ok = await showConfirmSheet(
      context,
      title: asAdmin ? 'Hapus kampanye ini?' : 'Batalkan kampanye?',
      message: asAdmin
          ? '${c.participants.length} peserta (${c.committedQty} pcs) ikut terhapus '
                'dan tidak bisa dikembalikan.'
          : 'Kampanye dan semua komitmennya akan dihapus.',
      confirmLabel: asAdmin ? 'Hapus kampanye' : 'Batalkan kampanye',
      cancelLabel: asAdmin ? 'Tidak jadi' : 'Tetap lanjut',
    );
    if (!ok || !mounted) return;
    await _run(() async {
      await _api.delete(c.id);
      if (mounted) Navigator.pop(context);
    }, asAdmin ? 'Kampanye dihapus.' : 'Kampanye dibatalkan.');
  }

  @override
  Widget build(BuildContext context) {
    final c = _campaign;
    return Theme(
      data: groupbuyTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: groupbuyAppBar(
            context,
            username: _user?.username,
            loaded: c != null,
            onAfterLogin: _load,
          ),
          bottomNavigationBar: const GroupbuyNavBar(),
          body: _error != null
              ? MessageView(
                  icon: Icons.cloud_off,
                  text: 'Gagal memuat kampanye.\n$_error',
                  onRetry: _load,
                )
              : c == null
              ? const SingleChildScrollView(child: SkeletonCards())
              : FadeIn(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      children: [
                        const GroupbuyBackRow(),
                        _summary(c),
                        const SizedBox(height: 14),
                        if (!(_user?.isSupplier ?? false)) ...[
                          _joinCard(c),
                          const SizedBox(height: 14),
                        ],
                        _participants(c),
                        const SizedBox(height: 18),
                        const GroupbuyFooter(),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  static const _body = TextStyle(
    color: GroupbuyColors.ink,
    fontSize: 12,
    height: 1.5,
  );

  static const _heading = TextStyle(
    color: GroupbuyColors.ink,
    fontSize: 18,
    fontWeight: FontWeight.w800,
  );

  /// Sama dengan web: setelah ada UMKM lain yang berkomitmen, pembuat tidak bisa lagi
  /// membatalkan komitmennya, mengubah batas waktu, atau menghapus kampanye.
  bool _creatorLocked(Campaign c) =>
      c.creator == _user?.username &&
      c.participants.any((p) => p.username != c.creator);

  Widget _summary(Campaign c) {
    final user = _user;
    final isAdmin = user?.isAdmin ?? false;
    // Sama dengan web: kampanye yang gagal tetap bisa dihapus pembuatnya, tapi batas
    // waktunya tidak bisa diubah lagi.
    final canDelete =
        !isAdmin &&
        user != null &&
        user.isUmkm &&
        c.creator == user.username &&
        !_creatorLocked(c);
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.productName,
                  style: _heading.copyWith(fontSize: 22),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(campaign: c),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${c.supplierName} · ${formatRupiah(c.unitPrice)} / pcs · min. order ${c.targetQty} pcs',
            style: _body,
          ),
          const SizedBox(height: 12),
          CampaignProgress(campaign: c),
          const SizedBox(height: 10),
          Text(
            'Batas waktu: ${formatDateTime(c.deadline)}\nDibuat oleh: ${c.creator}',
            style: _body,
          ),
          if (canDelete) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (c.isOpen) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _editDeadline(c),
                      child: const Text('Ubah Kampanye'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GroupbuyColors.red,
                      side: const BorderSide(color: GroupbuyColors.red),
                    ),
                    onPressed: _busy ? null : () => _delete(c),
                    child: const Text('Batalkan Kampanye'),
                  ),
                ),
              ],
            ),
          ],
          if (isAdmin) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: GroupbuyColors.red,
                side: const BorderSide(color: GroupbuyColors.red),
              ),
              onPressed: _busy ? null : () => _delete(c, asAdmin: true),
              child: const Text('Hapus Kampanye (Admin)'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _joinCard(Campaign c) {
    final user = _user;
    final String? blocked = !c.isOpen
        ? 'Kampanye ini sudah ${c.statusLabel.toLowerCase()}, komitmen tidak bisa diubah lagi.'
        : !(user?.isUmkm ?? false)
        ? 'Hanya akun UMKM yang bisa bergabung ke kampanye patungan.'
        : null;
    final mine = c.commitmentOf(user?.username);
    final locked = _creatorLocked(c);
    return GlowCard(
      child: SmoothSize(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Gabung patungan', style: _heading),
            const SizedBox(height: 10),
            if (user == null) ...[
              const Text('Login dulu buat ikut patungan.', style: _body),
              const SizedBox(height: 10),
              FilledButton(onPressed: _login, child: const Text('Login')),
            ] else if (blocked != null)
              Text(blocked, style: _body)
            else ...[
              TextField(
                controller: _qty,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  suffixIcon: QtyStepper(controller: _qty),
                  hintText: mine == null
                      ? 'Jumlah (pcs)'
                      : 'Jumlah baru (sekarang ${mine.qty} pcs)',
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _busy ? null : () => _join(c, mine),
                child: Text(mine == null ? 'Gabung' : 'Ubah Komitmen'),
              ),
              if (mine != null && !locked)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: GroupbuyColors.red,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: _busy ? null : () => _cancel(c, mine),
                    child: Text('Batalkan komitmen saya (${mine.qty} pcs)'),
                  ),
                ),
              if (locked) ...[
                const SizedBox(height: 10),
                const Text(
                  'Sudah ada UMKM lain yang bergabung, jadi batas waktu tidak bisa diubah '
                  'dan kampanye tidak bisa dibatalkan.',
                  style: _body,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _participants(Campaign c) {
    return GlowCard(
      child: SmoothSize(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Peserta (${c.participants.length})', style: _heading),
            const SizedBox(height: 8),
            if (c.participants.isEmpty)
              const Text('Belum ada yang gabung.', style: _body),
            for (final p in c.participants)
              Container(
                key: ValueKey('participant-${p.id}'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: GroupbuyColors.line),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: p.username,
                          style: _body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          children: [
                            for (final label in [
                              if (p.username == c.creator) 'Pembuat',
                              if (p.username == _user?.username) 'Anda',
                            ])
                              TextSpan(
                                text: ' · $label',
                                style: const TextStyle(
                                  color: GroupbuyColors.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Text('${p.qty} pcs', style: _body.copyWith(fontSize: 13)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
