import 'package:flutter/material.dart';

import '../models/campaign.dart';
import 'groupbuy_style.dart';

export 'groupbuy_style.dart';

/// "1500.00" -> "Rp1.500"
String formatRupiah(String amount) {
  final whole = (double.tryParse(amount) ?? 0).round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write('.');
    buffer.write(whole[i]);
  }
  return 'Rp$buffer';
}

String formatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}.${two(d.minute)}';
}

/// Pilih tanggal lalu jam. Batas sama dengan web: di masa depan, paling lama 90 hari.
Future<DateTime?> pickDeadline(BuildContext context, DateTime initial) async {
  final now = DateTime.now();
  final last = now.add(const Duration(days: 90));
  final start = initial.isBefore(now)
      ? now
      : (initial.isAfter(last) ? last : initial);
  final date = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: now,
    lastDate: last,
    helpText: 'Pilih batas waktu',
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(start),
    helpText: 'Pilih jam',
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

Future<bool> confirm(BuildContext context, String title, String message) async {
  final theme = groupbuyTheme(context);
  final result = await showDialog<bool>(
    context: context,
    // Dialog dibuka di luar tema halaman, jadi tema modul dipasang lagi di sini.
    builder: (ctx) => Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: GroupbuyColors.ink),
      ),
      child: AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: groupbuyFont,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Tombol naik/turun di ujung field jumlah, seperti di Figma.
class QtyStepper extends StatelessWidget {
  final TextEditingController controller;

  const QtyStepper({super.key, required this.controller});

  void _step(int delta) {
    final next = (int.tryParse(controller.text.trim()) ?? 0) + delta;
    controller.text = next < 1 ? '1' : '$next';
  }

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, String label, int delta) => InkWell(
      onTap: () => _step(delta),
      child: Icon(icon, size: 20, semanticLabel: label),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(Icons.keyboard_arrow_up, 'Tambah', 1),
          arrow(Icons.keyboard_arrow_down, 'Kurangi', -1),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final Campaign campaign;

  const StatusBadge({super.key, required this.campaign});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (campaign.status) {
      'OPEN' => (GroupbuyColors.lime, GroupbuyColors.ink),
      'LOCKED' => (const Color(0xFFDCECF8), const Color(0xFF2A6E9E)),
      _ => (const Color(0xFFFFC5C5), const Color(0xFFDB4A4A)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        campaign.statusLabel,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class CampaignProgress extends StatelessWidget {
  final Campaign campaign;

  const CampaignProgress({super.key, required this.campaign});

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    const style = TextStyle(
      color: Colors.black,
      fontSize: 12.2,
      letterSpacing: -0.37,
      fontWeight: FontWeight.w800,
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${c.committedQty} / ${c.targetQty} pcs',
                style: style,
              ),
            ),
            Text('${c.progressPercent}%', style: style),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 6,
            color: const Color(0xFFCDCDCD),
            alignment: Alignment.centerLeft,
            // Tanpa `begin`: tidak animasi saat pertama tampil, hanya saat nilainya berubah.
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (c.progressPercent / 100).clamp(0.0, 1.0)),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: groupbuyEaseInOut,
              builder: (_, value, fill) => FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1,
                child: fill,
              ),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0193CC),
                      Color(0xFFD6ECFF),
                      GroupbuyColors.lime,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CampaignCard extends StatelessWidget {
  final Campaign campaign;
  final VoidCallback? onTap;

  const CampaignCard({super.key, required this.campaign, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    const black50 = Color(0x80000000);
    return GlowCard(
      onTap: onTap,
      radius: 28,
      border: 2,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF333333),
                    fontSize: 20.7,
                    height: 1.3,
                    letterSpacing: -0.62,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(campaign: c),
            ],
          ),
          Text(
            '${c.supplierName} · ${formatRupiah(c.unitPrice)}/pcs',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: black50,
              fontSize: 13.7,
              height: 1.4,
              letterSpacing: -0.41,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          CampaignProgress(campaign: c),
          const SizedBox(height: 8),
          Text(
            'Batas waktu: ${formatDateTime(c.deadline)}',
            style: const TextStyle(
              color: black50,
              fontSize: 12,
              height: 1.587,
              letterSpacing: -0.36,
              fontWeight: FontWeight.w500,
            ),
          ),
          // Kampanye tertutup cukup ditandai badge; kartunya tetap bisa diketuk.
          if (c.isOpen) ...[
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                textStyle: const TextStyle(
                  fontFamily: groupbuyFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: onTap,
              child: const Text('Lihat & Gabung'),
            ),
          ],
        ],
      ),
    );
  }
}

class MessageView extends StatelessWidget {
  final IconData icon;
  final String text;
  final Future<void> Function()? onRetry;

  const MessageView({
    super.key,
    required this.icon,
    required this.text,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: GroupbuyColors.ink),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
