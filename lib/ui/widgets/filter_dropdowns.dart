import 'package:flutter/material.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/time_range.dart';
import 'package:dashboard/ui/widgets/app_dropdown.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Dropdown berlabel dengan gaya seragam; menunya muncul di bawah kolom ([AppDropdown]).
class FilterDropdown<T> extends StatelessWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => AppDropdown<T>(
        label: label,
        value: value,
        items: items,
        onChanged: onChanged,
        height: 54,
      );
}

/// Dropdown rentang waktu. Memilih "Pilih tanggal..." membuka pemilih tanggal.
class TimeRangeDropdown extends StatelessWidget {
  const TimeRangeDropdown({
    super.key,
    required this.range,
    required this.customRange,
    required this.onRange,
    required this.onCustom,
  });

  final TimeRange range;
  final DateTimeRange? customRange;
  final ValueChanged<TimeRange> onRange;
  final ValueChanged<DateTimeRange> onCustom;

  String _label(TimeRange r) {
    if (r == TimeRange.custom && customRange != null) {
      return '${kDayMonth.format(customRange!.start)} - ${kDayMonth.format(customRange!.end)}';
    }
    return r.label;
  }

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
      initialDateRange: customRange,
    );
    if (picked != null) onCustom(picked);
  }

  @override
  Widget build(BuildContext context) {
    return FilterDropdown<TimeRange>(
      label: 'Rentang waktu',
      value: range,
      items: [
        for (final r in TimeRange.values)
          AppDropdownItem<TimeRange>(value: r, label: _label(r)),
      ],
      onChanged: (r) {
        if (r == TimeRange.custom) {
          _pick(context);
        } else {
          onRange(r);
        }
      },
    );
  }
}

/// Dropdown sensor untuk Riwayat. null = semua sensor.
class SensorDropdown extends StatelessWidget {
  const SensorDropdown({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FilterDropdown<String?>(
      label: 'Sensor',
      value: value,
      items: [
        const AppDropdownItem<String?>(value: null, label: 'Semua sensor'),
        for (final c in ChannelNames.sensors)
          AppDropdownItem<String?>(value: c, label: ChannelNames.label(c)),
      ],
      onChanged: onChanged,
    );
  }
}
