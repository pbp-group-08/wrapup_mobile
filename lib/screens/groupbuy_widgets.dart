import 'package:flutter/material.dart';

import '../models/campaign.dart';
import '../theme.dart';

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

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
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

/// Dialog isian jumlah pcs. Hasil null kalau dibatalkan.
Future<int?> askQuantity(
  BuildContext context, {
  required String title,
  required String hint,
  int? initial,
}) {
  final controller = TextEditingController(text: initial?.toString() ?? '');
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Jumlah (pcs)',
          helperText: hint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final qty = int.tryParse(controller.text.trim());
            if (qty == null || qty < 1) return;
            Navigator.pop(ctx, qty);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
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
  );
  return result ?? false;
}

class StatusBadge extends StatelessWidget {
  final Campaign campaign;

  const StatusBadge({super.key, required this.campaign});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (campaign.status) {
      'OPEN' => (WrapUpColors.lime, WrapUpColors.navy),
      'LOCKED' => (WrapUpColors.green, Colors.white),
      _ => (Colors.grey.shade300, Colors.black87),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        campaign.statusLabel,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: c.progressPercent / 100,
            minHeight: 8,
            backgroundColor: WrapUpColors.cream,
            color: WrapUpColors.green,
          ),
        ),
        const SizedBox(height: 8),
        Text('${c.committedQty} / ${c.targetQty} pcs (${c.progressPercent}%)'),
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
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  StatusBadge(campaign: c),
                ],
              ),
              const SizedBox(height: 4),
              Text(c.supplierName, style: textTheme.bodySmall),
              const SizedBox(height: 12),
              CampaignProgress(campaign: c),
              const SizedBox(height: 4),
              Text(
                '${formatRupiah(c.unitPrice)} per pcs · Deadline ${formatDateTime(c.deadline)}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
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
            Icon(icon, size: 48, color: WrapUpColors.navy),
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
