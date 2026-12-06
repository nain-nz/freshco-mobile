import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dashboard/core/channel_colors.dart';
import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/time_range.dart';
import 'package:dashboard/ui/widgets/app_dropdown.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Hasil filter Riwayat: rentang waktu + sensor (komponen) yang ditampilkan.
class HistoryFilter {
  const HistoryFilter({required this.time, required this.channels});

  final TimeFilter time;
  final Set<String> channels;
}

/// Modal filter waktu (bottom sheet). Mengembalikan filter baru kalau pengguna
/// menekan Terapkan, atau null kalau ditutup.
Future<TimeFilter?> showTimeFilterSheet(
  BuildContext context, {
  required TimeFilter initial,
}) async {
  final res = await _show(context, initial: initial);
  return res?.time;
}

/// Filter yang sama dengan Grafik, ditambah pilihan komponen (sensor) yang tampil.
Future<HistoryFilter?> showHistoryFilterSheet(
  BuildContext context, {
  required TimeFilter initial,
  required Set<String> channels,
}) {
  return _show(context, initial: initial, channels: channels);
}

Future<HistoryFilter?> _show(
  BuildContext context, {
  required TimeFilter initial,
  Set<String>? channels,
}) {
  return showModalBottomSheet<HistoryFilter>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true, // menutupi navbar bawah
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TimeFilterSheet(initial: initial, initialChannels: channels),
  );
}

class _TimeFilterSheet extends StatefulWidget {
  const _TimeFilterSheet({required this.initial, this.initialChannels});

  final TimeFilter initial;

  /// null = filter waktu saja (Grafik); berisi = ada kartu Komponen (Riwayat).
  final Set<String>? initialChannels;

  @override
  State<_TimeFilterSheet> createState() => _TimeFilterSheetState();
}

class _TimeFilterSheetState extends State<_TimeFilterSheet> {
  late FilterMode _mode;
  late LastUnit _unit;
  late final TextEditingController _amount;
  late DateTime _from;
  late DateTime _to;
  late Set<String> _channels;

  bool get _withChannels => widget.initialChannels != null;

  static DateTime _minute(DateTime d) => DateTime(d.year, d.month, d.day, d.hour, d.minute);

  @override
  void initState() {
    super.initState();
    final f = widget.initial;
    final isLast = f.mode == FilterMode.last;
    _channels = {...?widget.initialChannels};
    _mode = f.mode;
    _unit = isLast ? f.unit : LastUnit.hour;
    _amount = TextEditingController(text: '${isLast ? f.amount : 24}');
    final now = _minute(DateTime.now());
    _to = isLast ? now : f.to!;
    _from = isLast ? now.subtract(const Duration(hours: 24)) : f.from!;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? get _amountValue => int.tryParse(_amount.text);

  /// Pesan kesalahan input yang sedang tampil, atau null kalau valid.
  String? get _error {
    if (_mode == FilterMode.last) {
      final v = _amountValue;
      if (v == null || v < 1 || v > _unit.max) {
        return 'Masukkan angka 1–${_unit.max} ${_unit.label}';
      }
      return null;
    }
    if (!_to.isAfter(_from)) return 'Waktu "Sampai" harus setelah "Dari"';
    if (_to.isAfter(DateTime.now())) return 'Waktu "Sampai" tidak boleh di masa depan';
    if (_to.difference(_from) > TimeFilter.maxSpan) return 'Rentang maksimal 7 hari';
    return null;
  }

  /// Gabungan kesalahan waktu dan komponen (kalau kartu Komponen tampil).
  String? get _anyError {
    final e = _error;
    if (e != null) return e;
    if (_withChannels && _channels.isEmpty) return 'Pilih minimal satu komponen';
    return null;
  }

  String get _historyHint => _mode == FilterMode.last
      ? 'Menampilkan data ${_amountValue ?? 0} ${_unit.label} terakhir'
      : 'Menampilkan data pada rentang ini';

  void _toggleChannel(String name) {
    setState(() {
      if (!_channels.add(name)) _channels.remove(name);
    });
  }

  void _toggleAllChannels() {
    setState(() {
      if (_channels.length == ChannelNames.sensors.length) {
        _channels.clear();
      } else {
        _channels = {...ChannelNames.sensors};
      }
    });
  }

  Duration get _span => _mode == FilterMode.last
      ? _unit.unit * (_amountValue ?? 0)
      : _to.difference(_from);

  void _setUnit(LastUnit u) {
    setState(() {
      _unit = u;
      final v = _amountValue;
      // ganti satuan: angka yang melebihi batas baru dipotong
      if (v != null && v > u.max) _amount.text = '${u.max}';
    });
  }

  void _reset() {
    setState(() {
      final now = _minute(DateTime.now());
      _mode = FilterMode.last;
      _unit = LastUnit.hour;
      _amount.text = '24';
      _to = now;
      _from = now.subtract(const Duration(hours: 24));
      if (_withChannels) _channels = {...ChannelNames.sensors};
    });
  }

  void _apply() {
    if (_anyError != null) return;
    Navigator.of(context).pop(
      HistoryFilter(
        time: _mode == FilterMode.last
            ? TimeFilter.last(amount: _amountValue!, unit: _unit)
            : TimeFilter.range(from: _from, to: _to),
        channels: _channels,
      ),
    );
  }

  void _setTime(bool isFrom, DateTime v) {
    setState(() {
      if (isFrom) {
        _from = v;
      } else {
        _to = v;
      }
    });
  }

  Future<void> _pickDate(bool isFrom) async {
    final cur = isFrom ? _from : _to;
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: cur.isAfter(now) ? now : cur,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (d == null || !mounted) return;
    _setTime(isFrom, DateTime(d.year, d.month, d.day, cur.hour, cur.minute));
  }

  Future<void> _pickClock(bool isFrom) async {
    final cur = isFrom ? _from : _to;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(cur),
    );
    if (t == null || !mounted) return;
    _setTime(isFrom, DateTime(cur.year, cur.month, cur.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final err = _error; // kesalahan input waktu (menandai kolom angka)
    final anyErr = _anyError; // kesalahan apa pun (baris info dan tombol Terapkan)
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isLast = _mode == FilterMode.last;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _withChannels ? 'Filter' : 'Filter waktu',
                      style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup',
                    icon: const SvgIcon('x', size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _OptionCard(
                selected: isLast,
                title: 'Terakhir',
                onSelect: () => setState(() => _mode = FilterMode.last),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      height: 44,
                      child: TextField(
                        controller: _amount,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        onChanged: (_) => setState(() {}),
                        style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText: 'angka',
                          isDense: true,
                          counterText: '',
                          filled: true,
                          fillColor: scheme.surface,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                          enabledBorder: _border(
                            err != null && isLast ? scheme.error : scheme.outline.withValues(alpha: 0.6),
                          ),
                          focusedBorder: _border(
                            err != null && isLast ? scheme.error : scheme.primary,
                            width: 2,
                          ),
                          border: _border(scheme.outline),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppDropdown<LastUnit>(
                        height: 44,
                        backgroundColor: scheme.surface,
                        value: _unit,
                        items: [
                          for (final u in LastUnit.values)
                            AppDropdownItem<LastUnit>(value: u, label: u.label),
                        ],
                        onChanged: _setUnit,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _OptionCard(
                selected: !isLast,
                title: 'Rentang waktu',
                onSelect: () => setState(() => _mode = FilterMode.range),
                child: Column(
                  children: [
                    _RangeRow(
                      label: 'Dari',
                      value: _from,
                      onDate: () => _pickDate(true),
                      onClock: () => _pickClock(true),
                    ),
                    const SizedBox(height: 8),
                    _RangeRow(
                      label: 'Sampai',
                      value: _to,
                      onDate: () => _pickDate(false),
                      onClock: () => _pickClock(false),
                    ),
                  ],
                ),
              ),
              if (_withChannels) ...[
                const SizedBox(height: 10),
                _ComponentsCard(
                  selected: _channels,
                  dark: dark,
                  onToggle: _toggleChannel,
                  onToggleAll: _toggleAllChannels,
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 12, 2, 14),
                child: Row(
                  children: [
                    SvgIcon(
                      'info',
                      size: 16,
                      color: anyErr != null ? scheme.error : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        anyErr ?? (_withChannels ? _historyHint : intervalHint(_span)),
                        style: text.bodySmall?.copyWith(
                          color: anyErr != null ? scheme.error : scheme.onSurfaceVariant,
                          fontWeight: anyErr != null ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Tooltip(
                    message: 'Reset',
                    child: OutlinedButton(
                      onPressed: _reset,
                      style: OutlinedButton.styleFrom(
                        fixedSize: const Size(50, 50),
                        minimumSize: const Size(50, 50),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const SvgIcon('rotate-ccw', size: 20),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: anyErr == null ? _apply : null,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static OutlineInputBorder _border(Color c, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: width),
      );
}

/// Kartu pilihan bergaya radio. Isi yang tidak dipilih diredupkan dan tidak bisa
/// disentuh; menyentuh kartu memilihnya.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.selected,
    required this.title,
    required this.onSelect,
    required this.child,
  });

  final bool selected;
  final String title;
  final VoidCallback onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer.withValues(alpha: 0.35) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? scheme.primary : scheme.outline,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration:
                              BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 12),
            Opacity(
              opacity: selected ? 1 : 0.45,
              child: AbsorbPointer(absorbing: !selected, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu pilihan komponen (sensor) yang tampil di tabel Riwayat. Bergaya sama dengan
/// kartu waktu yang aktif; tiap sensor punya checkbox dan titik warna seperti di Grafik.
class _ComponentsCard extends StatelessWidget {
  const _ComponentsCard({
    required this.selected,
    required this.dark,
    required this.onToggle,
    required this.onToggleAll,
  });

  final Set<String> selected;
  final bool dark;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final all = selected.length == ChannelNames.sensors.length;
    final names = ChannelNames.sensors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Komponen',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    children: [
                      TextSpan(
                        text: '  ${selected.length} dipilih',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onToggleAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    all ? 'Kosongkan' : 'Pilih semua',
                    style: text.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < names.length; i += 2)
            Padding(
              padding: EdgeInsets.only(bottom: i + 2 < names.length ? 8 : 0),
              child: Row(
                children: [
                  Expanded(
                    child: _ComponentItem(
                      name: names[i],
                      checked: selected.contains(names[i]),
                      dark: dark,
                      onTap: () => onToggle(names[i]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: i + 1 < names.length
                        ? _ComponentItem(
                            name: names[i + 1],
                            checked: selected.contains(names[i + 1]),
                            dark: dark,
                            onTap: () => onToggle(names[i + 1]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ComponentItem extends StatelessWidget {
  const _ComponentItem({
    required this.name,
    required this.checked,
    required this.dark,
    required this.onTap,
  });

  final String name;
  final bool checked;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: checked ? scheme.primary : scheme.outlineVariant,
        width: 1.5,
      ),
    );
    return Semantics(
      checked: checked,
      label: ChannelNames.label(name),
      child: Material(
        color: scheme.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: checked ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(5),
                      border: checked
                          ? null
                          : Border.all(color: scheme.outline, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: checked
                        ? SvgIcon('check', size: 13, color: scheme.onPrimary)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: channelColor(name, dark: dark),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      ChannelNames.label(name),
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({
    required this.label,
    required this.value,
    required this.onDate,
    required this.onClock,
  });

  final String label;
  final DateTime value;
  final VoidCallback onDate;
  final VoidCallback onClock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(label, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ),
        Expanded(child: _PickField(label: fmtDateLong(value), icon: 'calendar', onTap: onDate)),
        const SizedBox(width: 8),
        SizedBox(
          width: 100,
          child: _PickField(label: fmtClock(value), icon: 'clock', onTap: onClock),
        ),
      ],
    );
  }
}

class _PickField extends StatelessWidget {
  const _PickField({required this.label, required this.icon, required this.onTap});

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: scheme.outline.withValues(alpha: 0.6)),
    );
    return Material(
      color: scheme.surface,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 6),
                SvgIcon(icon, size: 18, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
