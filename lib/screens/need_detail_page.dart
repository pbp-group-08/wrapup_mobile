import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/need.dart';
import '../widgets/app_drawer.dart';
import '../widgets/need_ui.dart';
import '../widgets/wrapup_chrome.dart';
import '../widgets/wrapup_sheets.dart';
import 'login_page.dart';
import 'need_form_page.dart';

/// Halaman detail untuk melihat informasi lengkap satu kebutuhan kemasan
/// serta aksi edit, hapus, dan tandai terpenuhi untuk author.
class NeedDetailPage extends StatefulWidget {
  final int needId;
  final Need? initialNeed;

  const NeedDetailPage({
    super.key,
    required this.needId,
    this.initialNeed,
  });

  @override
  State<NeedDetailPage> createState() => _NeedDetailPageState();
}

class _NeedDetailPageState extends State<NeedDetailPage> {
  late Future<Need> _needFuture;
  bool _isActionLoading = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _needFuture = _fetchNeedDetail();
  }

  Future<Need> _fetchNeedDetail() async {
    final request = context.read<CookieRequest>();
    final response =
        await request.get(apiUrl('/needs/api/needs/${widget.needId}/'));
    if (response is Map && response['error'] != null) {
      throw Exception(response['error']);
    }
    return Need.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> _refresh() async {
    final next = _fetchNeedDetail();
    setState(() {
      _needFuture = next;
    });
    try {
      await next;
    } catch (_) {
      // Error ditangani oleh FutureBuilder.
    }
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

  Future<void> _handleFulfill(Need need) async {
    final confirm = await showConfirmSheet(
      context,
      title: 'Tandai Terpenuhi',
      message:
          'Apakah Anda yakin kebutuhan ini sudah terpenuhi oleh supplier?',
      confirmLabel: 'Tandai Terpenuhi',
      cancelLabel: 'Batal',
      danger: false,
    );

    if (!confirm || !mounted) return;

    setState(() => _isActionLoading = true);
    final request = context.read<CookieRequest>();
    try {
      final response = await request.postJson(
        apiUrl('/needs/api/needs/${need.id}/fulfill/'),
        jsonEncode({}),
      );

      if (!mounted) return;
      if (response is Map && response['status'] == 'FULFILLED') {
        _hasChanges = true;
        showNeedSnackBar(
          context,
          'Kebutuhan ditandai terpenuhi.',
          isError: false,
        );
        await _refresh();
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
          'Gagal menandai terpenuhi: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _login() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    _hasChanges = true;
    if (mounted) await _refresh();
  }

  Future<void> _handleDelete(Need need, {required bool isAuthor}) async {
    final confirm = await showConfirmSheet(
      context,
      title: 'Hapus Kebutuhan',
      message: isAuthor
          ? 'Apakah Anda yakin ingin menghapus kebutuhan ini? Tindakan ini tidak dapat dibatalkan.'
          : 'Kebutuhan dari ${need.author} akan dihapus. Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Hapus Kebutuhan',
      cancelLabel: 'Batal',
      danger: true,
    );

    if (!confirm || !mounted) return;

    setState(() => _isActionLoading = true);
    final request = context.read<CookieRequest>();
    try {
      final response = await request.postJson(
        apiUrl('/needs/api/needs/${need.id}/delete/'),
        jsonEncode({}),
      );

      if (!mounted) return;
      if (response is Map && response['deleted'] != null) {
        showNeedSnackBar(
          context,
          'Kebutuhan berhasil dihapus.',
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
          'Gagal menghapus kebutuhan: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleEdit(Need need) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NeedFormPage(need: need),
      ),
    );
    if (updated == true) {
      _hasChanges = true;
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final currentUsername = request.jsonData['username']?.toString();
    final username =
        request.loggedIn ? currentUsername ?? '' : null;

    return Theme(
      data: needTheme(context),
      child: Builder(
        builder: (context) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.pop(context, _hasChanges);
            }
          },
          child: Scaffold(
            appBar: needAppBar(
              context,
              username: username,
              onAfterLogin: _refresh,
            ),
            drawer: const AppDrawer(),
            bottomNavigationBar: const NeedNavBar(),
            body: FutureBuilder<Need>(
              future: _needFuture,
              initialData: widget.initialNeed,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: SkeletonCards(),
                  );
                }
                if (snapshot.hasError && !snapshot.hasData) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Gagal memuat detail kebutuhan:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _refresh,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final need = snapshot.data!;
                final bool isAuthor = request.loggedIn &&
                    currentUsername != null &&
                    currentUsername == need.author;

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      NeedBackRow(
                        label: 'Papan Kebutuhan',
                        onTap: () => Navigator.pop(context, _hasChanges),
                      ),
                    const SizedBox(height: 4),
                    NeedStyledCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                child: NeedPillBadge(
                                  label: need.packagingType,
                                  tone: NeedBadgeTone.outline,
                                ),
                              ),
                              const SizedBox(width: 8),
                              NeedPillBadge(
                                label: need.statusLabel,
                                tone: need.isFulfilled
                                    ? NeedBadgeTone.fulfilled
                                    : NeedBadgeTone.open,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            need.title,
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 20.0,
                              fontWeight: FontWeight.w800,
                              color: NeedUiColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              children: [
                                const WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: NeedUiColors.danger,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      ' ${need.city}, ${need.province} · Oleh: ${need.author} · ${need.formattedDate}',
                                ),
                              ],
                            ),
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: NeedUiColors.muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Target Jumlah',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: NeedUiColors.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatThousands(need.quantity)} pcs',
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: NeedUiColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    NeedStyledCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Deskripsi Kebutuhan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: NeedUiColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            need.description,
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              height: 1.5,
                              color: NeedUiColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isAuthor) ...[
                      if (!need.isFulfilled) ...[
                        NeedPillButton(
                          label: 'Tandai Terpenuhi',
                          variant: NeedButtonVariant.yellow,
                          isLoading: _isActionLoading,
                          onPressed: () => _handleFulfill(need),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: NeedPillButton(
                              label: 'Edit Kebutuhan',
                              variant: NeedButtonVariant.dark,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _handleEdit(need),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: NeedPillButton(
                              label: 'Hapus',
                              variant: NeedButtonVariant.danger,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _handleDelete(need, isAuthor: true),
                            ),
                          ),
                        ],
                      ),
                    ] else if (isAdminSession(request)) ...[
                      NeedPillButton(
                        label: 'Hapus Kebutuhan (Admin)',
                        variant: NeedButtonVariant.danger,
                        isLoading: _isActionLoading,
                        onPressed: () => _handleDelete(need, isAuthor: false),
                      ),
                    ] else if (!request.loggedIn && !need.isFulfilled) ...[
                      NeedPillButton(
                        label: 'Login untuk Merespons',
                        variant: NeedButtonVariant.dark,
                        onPressed: _login,
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: NeedUiColors.blueBg,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          need.isFulfilled
                              ? 'Kebutuhan ini telah terpenuhi oleh supplier.'
                              : 'Tertarik? Hubungi UMKM ini secara langsung.',
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: NeedUiColors.blueText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}
