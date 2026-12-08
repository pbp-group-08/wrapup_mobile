import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';

/// Komponen bersama pengganti dialog, dropdown, pemilih waktu, dan spinner bawaan
/// Material. Boleh dipakai semua modul:
///
/// * [showConfirmSheet] pengganti `showDialog` + `AlertDialog` konfirmasi.
/// * [showPickerSheet] pengganti `DropdownButtonFormField`.
/// * [showDeadlineSheet] pengganti `showDatePicker` + `showTimePicker`.
/// * [SkeletonCards] dan [LoadingDots] pengganti `CircularProgressIndicator`.

const _ink = Color(0xFF262626);
const _muted = Color(0xFF62696B);
const _line = Color(0xFFDDDFDD);
const _soft = Color(0xFFF6F8F6);
const _red = Color(0xFFD64646);
const _font = 'PlusJakartaSans';

TextStyle _text(double size, FontWeight weight, [Color color = _ink]) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: weight,
      color: color,
    );

Future<T?> _showSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => Padding(
      // Naik mengikuti keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCDD4D2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

ButtonStyle _filled(Color color) => FilledButton.styleFrom(
  backgroundColor: color,
  foregroundColor: Colors.white,
  disabledBackgroundColor: _line,
  shape: const StadiumBorder(),
  minimumSize: const Size(0, 48),
  textStyle: const TextStyle(
    fontFamily: _font,
    fontSize: 13,
    fontWeight: FontWeight.w800,
  ),
);

/// Konfirmasi. Tombol utama menyebut aksinya, bukan "Ya". Mengembalikan `true`
/// hanya kalau tombol utama ditekan.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Tidak jadi',
  bool danger = true,
  IconData? icon,
}) async {
  final result = await _showSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: danger
                    ? const Color(0xFFFDEAEA)
                    : const Color(0xFFEEFBC2),
              ),
              child: Icon(
                icon ??
                    (danger
                        ? Icons.warning_amber_rounded
                        : Icons.help_outline_rounded),
                color: danger ? _red : _ink,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: _text(20, FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _text(13, FontWeight.w500, _muted),
          ),
          const SizedBox(height: 22),
          FilledButton(
            style: _filled(danger ? _red : _ink),
            onPressed: () => Navigator.pop(sheet, true),
            child: Text(confirmLabel),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _ink,
              side: const BorderSide(color: _ink),
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
              textStyle: const TextStyle(
                fontFamily: _font,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            onPressed: () => Navigator.pop(sheet, false),
            child: Text(cancelLabel),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Daftar pilihan dengan kolom cari. Mengembalikan pilihan, atau `null` kalau ditutup.
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T) labelOf,
  String Function(T)? subtitleOf,
  T? selected,
}) {
  return _showSheet<T>(
    context,
    _PickerList<T>(
      title: title,
      options: options,
      labelOf: labelOf,
      subtitleOf: subtitleOf,
      selected: selected,
    ),
  );
}

class _PickerList<T> extends StatefulWidget {
  final String title;
  final List<T> options;
  final String Function(T) labelOf;
  final String Function(T)? subtitleOf;
  final T? selected;

  const _PickerList({
    required this.title,
    required this.options,
    required this.labelOf,
    this.subtitleOf,
    this.selected,
  });

  @override
  State<_PickerList<T>> createState() => _PickerListState<T>();
}

class _PickerListState<T> extends State<_PickerList<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shown = widget.options.where((o) {
      final haystack =
          '${widget.labelOf(o)} ${widget.subtitleOf?.call(o) ?? ''}';
      return haystack.toLowerCase().contains(_query.toLowerCase());
    }).toList();
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: color),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: _text(22, FontWeight.w800)),
        const SizedBox(height: 12),
        if (widget.options.length > 5) ...[
          TextField(
            style: _text(13, FontWeight.w500),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Cari...',
              prefixIcon: const Icon(Icons.search, size: 18),
              border: border(_ink),
              enabledBorder: border(_ink),
              focusedBorder: border(const Color(0xFF3F93CC)),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
        ],
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Tidak ada yang cocok.',
              textAlign: TextAlign.center,
              style: _text(13, FontWeight.w500, _muted),
            ),
          ),
        for (final option in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Material(
              color: option == widget.selected
                  ? const Color(0xFFF6FFB0)
                  : Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.pop(context, option),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.labelOf(option),
                              style: _text(14, FontWeight.w800),
                            ),
                            if (widget.subtitleOf != null)
                              Text(
                                widget.subtitleOf!(option),
                                style: _text(11, FontWeight.w500, _muted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        option == widget.selected
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        color: option == widget.selected
                            ? _ink
                            : const Color(0xFFCDD4D2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Jam bawaan kalau jam awal sudah lewat.
const _endOfDay = TimeOfDay(hour: 23, minute: 59);

/// Tanggal dan jam dalam satu sheet. Hasilnya selalu di masa depan dan paling
/// lama [maxDays] hari dari sekarang.
Future<DateTime?> showDeadlineSheet(
  BuildContext context, {
  required DateTime initial,
  int maxDays = 90,
}) {
  return _showSheet<DateTime>(
    context,
    _DeadlinePicker(initial: initial, maxDays: maxDays),
  );
}

class _DeadlinePicker extends StatefulWidget {
  final DateTime initial;
  final int maxDays;

  const _DeadlinePicker({required this.initial, required this.maxDays});

  @override
  State<_DeadlinePicker> createState() => _DeadlinePickerState();
}

class _DeadlinePickerState extends State<_DeadlinePicker> {
  final DateTime _now = DateTime.now();

  late final DateTime _today = DateTime(_now.year, _now.month, _now.day);
  // Sehari sebelum batas, supaya semua jam di hari terakhir tetap sah.
  late final DateTime _last = _plus(widget.maxDays - 1);
  // Lewat jam 23.59 hari ini tidak punya pilihan jam lagi.
  late final DateTime _first = _at(_today, _endOfDay).isAfter(_now)
      ? _today
      : _plus(1);

  late DateTime _date;
  late TimeOfDay _time;
  late DateTime _month;

  DateTime _plus(int days) =>
      DateTime(_today.year, _today.month, _today.day + days);

  DateTime _at(DateTime date, TimeOfDay time) =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  late final FixedExtentScrollController _hours;
  late final FixedExtentScrollController _minutes;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    var date = DateTime(i.year, i.month, i.day);
    if (date.isBefore(_first)) date = _first;
    if (date.isAfter(_last)) date = _last;
    _time = TimeOfDay(hour: i.hour, minute: i.minute);
    _date = date;
    _month = DateTime(date.year, date.month);
    if (!_at(date, _time).isAfter(_now)) _time = _endOfDay;
    _hours = FixedExtentScrollController(initialItem: _time.hour);
    _minutes = FixedExtentScrollController(initialItem: _time.minute);
  }

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  void _select(DateTime date) {
    _date = date;
    _month = DateTime(date.year, date.month);
  }

  Widget _wheel(
    String name,
    FixedExtentScrollController controller,
    int count,
    ValueChanged<int> onChanged,
  ) {
    return SizedBox(
      width: 72,
      child: Semantics(
        label: name,
        child: CupertinoPicker(
          key: ValueKey('wheel-$name'),
          scrollController: controller,
          itemExtent: 34,
          looping: true,
          selectionOverlay: null,
          // Perputaran melewati ujung mengembalikan indeks di luar rentang.
          onSelectedItemChanged: (i) => setState(() => onChanged(i % count)),
          children: [
            for (var i = 0; i < count; i++)
              Center(
                child: Text(
                  i.toString().padLeft(2, '0'),
                  textScaler: TextScaler.noScaling,
                  style: _text(20, FontWeight.w800),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(DateTime? day) {
    if (day == null) return const SizedBox(height: 40);
    final enabled = !day.isBefore(_first) && !day.isAfter(_last);
    final selected = day == _date;
    return InkResponse(
      onTap: enabled ? () => setState(() => _select(day)) : null,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? _ink : null,
            border: day == _today && !selected ? Border.all(color: _ink) : null,
          ),
          child: Text(
            '${day.day}',
            key: ValueKey('day-${day.month}-${day.day}'),
            textScaler: TextScaler.noScaling,
            style: _text(
              12,
              FontWeight.w700,
              selected
                  ? Colors.white
                  : (enabled ? _ink : const Color(0xFFB9C0BD)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offset = _month.weekday - 1; // Senin di kolom pertama.
    final length = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = <DateTime?>[
      for (var i = 0; i < offset; i++) null,
      for (var d = 1; d <= length; d++) DateTime(_month.year, _month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final canBack = _month.isAfter(DateTime(_first.year, _first.month));
    final canNext = _month.isBefore(DateTime(_last.year, _last.month));
    void move(int by) =>
        setState(() => _month = DateTime(_month.year, _month.month + by));
    String two(int n) => n.toString().padLeft(2, '0');
    String clock(TimeOfDay t) => '${two(t.hour)}.${two(t.minute)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Batas waktu', style: _text(22, FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: canBack ? () => move(-1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_months[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: _text(14, FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: canNext ? () => move(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final name in const [
              'Sen',
              'Sel',
              'Rab',
              'Kam',
              'Jum',
              'Sab',
              'Min',
            ])
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: _text(11, FontWeight.w700, _muted),
                ),
              ),
          ],
        ),
        for (var row = 0; row < cells.length; row += 7)
          Row(
            children: [
              for (final day in cells.sublist(row, row + 7))
                Expanded(child: _day(day)),
            ],
          ),
        const SizedBox(height: 10),
        Text('Jam (WIB)', style: _text(13, FontWeight.w800)),
        const SizedBox(height: 8),
        SizedBox(
          height: 108,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 36,
                decoration: BoxDecoration(
                  color: _soft,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _wheel(
                    'jam',
                    _hours,
                    24,
                    (h) => _time = TimeOfDay(hour: h, minute: _time.minute),
                  ),
                  Text(':', style: _text(20, FontWeight.w800)),
                  _wheel(
                    'menit',
                    _minutes,
                    60,
                    (m) => _time = TimeOfDay(hour: _time.hour, minute: m),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: _filled(_ink),
          onPressed: _at(_date, _time).isAfter(_now)
              ? () => Navigator.pop(context, _at(_date, _time))
              : null,
          child: Text(
            _at(_date, _time).isAfter(_now)
                ? 'Pakai ${_date.day} ${_months[_date.month - 1].substring(0, 3)}, '
                      '${clock(_time)}'
                : 'Jam itu sudah lewat',
          ),
        ),
      ],
    );
  }
}

/// Kerangka kartu abu-abu selagi daftar dimuat.
class SkeletonCards extends StatelessWidget {
  final int count;

  const SkeletonCards({super.key, this.count = 2});

  @override
  Widget build(BuildContext context) {
    Widget bar(double? width, double height) => Container(
      width: width,
      height: height,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1EF),
        borderRadius: BorderRadius.circular(999),
      ),
    );
    return Semantics(
      label: 'Memuat',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                decoration: BoxDecoration(
                  color: _soft.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFCDE6EE), width: 3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(170, 20),
                    bar(110, 12),
                    bar(null, 8),
                    bar(140, 10),
                    bar(null, 38),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tiga titik untuk tombol yang sedang menyimpan.
class LoadingDots extends StatelessWidget {
  final Color color;

  const LoadingDots({super.key, this.color = _muted});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memproses',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final alpha in const [1.0, 0.65, 0.35])
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: alpha),
              ),
            ),
        ],
      ),
    );
  }
}
