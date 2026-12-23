import 'package:flutter/material.dart';

import '../models/product.dart';
import 'groupbuy_style.dart';

/// Pilihan filter daftar kampanye; dipakai chip dan bottom sheet.
class GroupbuyFilter {
  static const statuses = {
    null: 'Semua',
    'OPEN': 'Terbuka',
    'LOCKED': 'Terkunci',
    'FAILED': 'Gagal',
  };

  final String? status;
  final int? materialId;
  final bool foodGrade;
  final bool mine;

  const GroupbuyFilter({
    this.status,
    this.materialId,
    this.foodGrade = false,
    this.mine = false,
  });

  // Status dan material boleh kembali ke null ("Semua"), jadi punya method sendiri.
  GroupbuyFilter withStatus(String? value) => GroupbuyFilter(
    status: value,
    materialId: materialId,
    foodGrade: foodGrade,
    mine: mine,
  );

  GroupbuyFilter withMaterial(int? value) => GroupbuyFilter(
    status: status,
    materialId: value,
    foodGrade: foodGrade,
    mine: mine,
  );

  GroupbuyFilter copyWith({bool? foodGrade, bool? mine}) => GroupbuyFilter(
    status: status,
    materialId: materialId,
    foodGrade: foodGrade ?? this.foodGrade,
    mine: mine ?? this.mine,
  );
}

/// Buka bottom sheet filter. Hasil null berarti ditutup tanpa diterapkan.
/// [count] dipakai untuk label tombol "Tampilkan N kampanye".
Future<GroupbuyFilter?> showGroupbuyFilter(
  BuildContext context, {
  required GroupbuyFilter initial,
  required bool showMine,
  required Future<List<MaterialOption>> materials,
  required Future<int> Function(GroupbuyFilter) count,
}) {
  return showModalBottomSheet<GroupbuyFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    builder: (_) => _FilterSheet(
      initial: initial,
      showMine: showMine,
      materials: materials,
      count: count,
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  final GroupbuyFilter initial;
  final bool showMine;
  final Future<List<MaterialOption>> materials;
  final Future<int> Function(GroupbuyFilter) count;

  const _FilterSheet({
    required this.initial,
    required this.showMine,
    required this.materials,
    required this.count,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late GroupbuyFilter _filter = widget.initial;
  late Future<int> _count = widget.count(_filter);

  void _set(GroupbuyFilter filter) => setState(() {
    _filter = filter;
    _count = widget.count(filter);
  });

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(
      color: GroupbuyColors.ink,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );
    Widget chips(List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      child: Wrap(spacing: 7, runSpacing: 7, children: children),
    );
    Widget toggle(String label, bool value, ValueChanged<bool> onChanged) =>
        Row(
          children: [
            Expanded(child: Text(label, style: heading)),
            Switch(
              key: ValueKey('switch-$label'),
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFF2E9E5B),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFD5D8D8),
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
          ],
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD5D8D8),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('Filter', style: heading.copyWith(fontSize: 24)),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2A6E9E),
                  textStyle: const TextStyle(
                    fontFamily: groupbuyFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () => _set(const GroupbuyFilter()),
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Status', style: heading),
          chips([
            for (final entry in GroupbuyFilter.statuses.entries)
              GroupbuyChip(
                label: entry.value,
                selected: _filter.status == entry.key,
                onTap: () => _set(_filter.withStatus(entry.key)),
              ),
          ]),
          const Text('Material', style: heading),
          FutureBuilder<List<MaterialOption>>(
            future: widget.materials,
            builder: (_, snapshot) => chips([
              GroupbuyChip(
                label: 'Semua',
                selected: _filter.materialId == null,
                onTap: () => _set(_filter.withMaterial(null)),
              ),
              for (final material in snapshot.data ?? const <MaterialOption>[])
                GroupbuyChip(
                  label: material.name,
                  selected: _filter.materialId == material.id,
                  onTap: () => _set(_filter.withMaterial(material.id)),
                ),
            ]),
          ),
          toggle(
            'Food grade',
            _filter.foodGrade,
            (value) => _set(_filter.copyWith(foodGrade: value)),
          ),
          if (widget.showMine)
            toggle(
              'Kampanye saya',
              _filter.mine,
              (value) => _set(_filter.copyWith(mine: value)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context, _filter),
            child: FutureBuilder<int>(
              future: _count,
              builder: (_, snapshot) => Text(
                snapshot.connectionState == ConnectionState.done &&
                        snapshot.hasData
                    ? 'Tampilkan ${snapshot.data} kampanye'
                    : 'Tampilkan kampanye',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
