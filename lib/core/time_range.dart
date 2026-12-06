import 'package:flutter/material.dart' show DateTimeRange;

/// Pilihan rentang waktu untuk Grafik dan Riwayat (dipakai dropdown yang sama).
enum TimeRange {
  h1('1 jam', Duration(hours: 1)),
  h3('3 jam', Duration(hours: 3)),
  h6('6 jam', Duration(hours: 6)),
  h12('12 jam', Duration(hours: 12)),
  h24('24 jam', Duration(hours: 24)),
  d3('3 hari', Duration(days: 3)),
  d7('7 hari', Duration(days: 7)),
  d14('14 hari', Duration(days: 14)),
  d30('30 hari', Duration(days: 30)),
  custom('Pilih tanggal...', null);

  const TimeRange(this.label, this.duration);

  final String label;

  /// Panjang rentang dihitung mundur dari sekarang; null untuk [custom].
  final Duration? duration;
}

/// Ukuran bucket grafik menurut panjang rentang: makin pendek rentangnya makin
/// rapat, supaya jumlah titik tetap wajar (sekitar 12 sampai 170 titik).
String chartInterval(Duration span) {
  if (span <= const Duration(hours: 1)) return '5min';
  if (span <= const Duration(hours: 6)) return '15min';
  if (span <= const Duration(hours: 12)) return '30min';
  if (span <= const Duration(days: 7)) return 'hour';
  if (span <= const Duration(days: 14)) return '6hour';
  return 'day';
}

/// Batas waktu nyata dari pilihan rentang. [custom] dipotong sampai sekarang.
({DateTime from, DateTime to}) resolveRange(TimeRange range, DateTimeRange? custom,
    {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (range == TimeRange.custom && custom != null) {
    final from = DateTime(custom.start.year, custom.start.month, custom.start.day);
    var to = DateTime(custom.end.year, custom.end.month, custom.end.day, 23, 59, 59, 999);
    if (to.isAfter(n)) to = n;
    return (from: from, to: to);
  }
  final d = range.duration ?? const Duration(hours: 24);
  return (from: n.subtract(d), to: n);
}

// ---------------------------------------------------------------------------
// Filter waktu Grafik (modal filter): "Terakhir N jam/hari" atau rentang
// tanggal + jam. TimeRange di atas tetap dipakai Riwayat.
// ---------------------------------------------------------------------------

/// Satuan untuk filter "Terakhir", beserta batas angka maksimalnya.
enum LastUnit {
  hour('jam', Duration(hours: 1), 72),
  day('hari', Duration(days: 1), 7);

  const LastUnit(this.label, this.unit, this.max);

  final String label;
  final Duration unit;

  /// Angka terbesar yang boleh dimasukkan untuk satuan ini.
  final int max;
}

enum FilterMode { last, range }

class TimeFilter {
  /// "Terakhir [amount] [unit]", dihitung mundur dari sekarang.
  const TimeFilter.last({this.amount = 24, this.unit = LastUnit.hour})
      : mode = FilterMode.last,
        from = null,
        to = null;

  /// Rentang tetap dari [from] sampai [to] (tanggal + jam).
  const TimeFilter.range({required DateTime this.from, required DateTime this.to})
      : mode = FilterMode.range,
        amount = 0,
        unit = LastUnit.hour;

  static const TimeFilter defaultFilter = TimeFilter.last();

  /// Rentang maksimal untuk filter rentang waktu.
  static const Duration maxSpan = Duration(days: 7);

  final FilterMode mode;
  final int amount;
  final LastUnit unit;
  final DateTime? from;
  final DateTime? to;

  bool get isDefault =>
      mode == FilterMode.last && amount == 24 && unit == LastUnit.hour;

  /// Batas waktu nyata. Akhir rentang tidak pernah melewati sekarang.
  ({DateTime from, DateTime to}) resolve({DateTime? now}) {
    final n = now ?? DateTime.now();
    if (mode == FilterMode.range) {
      final end = to!.isAfter(n) ? n : to!;
      return (from: from!, to: end);
    }
    return (from: n.subtract(unit.unit * amount), to: n);
  }

  /// Teks ringkas untuk chip di bawah judul.
  String summary({DateTime? now}) {
    if (mode == FilterMode.last) return 'Terakhir $amount ${unit.label}';
    final year = (now ?? DateTime.now()).year;
    String f(DateTime d) =>
        '${d.day} ${_bulan[d.month - 1]}${d.year == year ? '' : ' ${d.year}'} ${fmtClock(d)}';
    return '${f(from!)} – ${f(to!)}';
  }
}

const List<String> _bulan = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// 03 Nov 2026 (nama bulan Indonesia tanpa perlu inisialisasi locale).
String fmtDateLong(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month - 1]} ${d.year}';

/// 03 Nov
String fmtDateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month - 1]}';

/// 08:05:09
String fmtClockSec(DateTime d) =>
    '${fmtClock(d)}:${d.second.toString().padLeft(2, '0')}';

/// 08:05
String fmtClock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// 'per jam', 'per 15 menit', ... untuk nama bucket dari [chartInterval].
String intervalLabel(String interval) {
  switch (interval) {
    case '5min':
      return 'per 5 menit';
    case '15min':
      return 'per 15 menit';
    case '30min':
      return 'per 30 menit';
    case 'hour':
      return 'per jam';
    case '6hour':
      return 'per 6 jam';
    default:
      return 'per hari';
  }
}

Duration _intervalDuration(String interval) {
  switch (interval) {
    case '5min':
      return const Duration(minutes: 5);
    case '15min':
      return const Duration(minutes: 15);
    case '30min':
      return const Duration(minutes: 30);
    case 'hour':
      return const Duration(hours: 1);
    case '6hour':
      return const Duration(hours: 6);
    default:
      return const Duration(days: 1);
  }
}

/// Panjang satu bucket untuk nama interval dari [chartInterval].
Duration intervalDuration(String interval) => _intervalDuration(interval);

/// Keterangan di modal: "Titik per jam · sekitar 24 titik".
String intervalHint(Duration span) {
  final interval = chartInterval(span);
  final n = (span.inMinutes / _intervalDuration(interval).inMinutes).ceil();
  return 'Titik ${intervalLabel(interval)} · sekitar ${n < 1 ? 1 : n} titik';
}
