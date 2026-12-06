import 'package:dashboard/data/models/setting.dart';

DateTime _time(dynamic v) => DateTime.parse(v as String).toLocal();

/// Satu pembacaan sensor (dari REST: history dan latest).
class Reading {
  const Reading({
    required this.time,
    required this.channel,
    required this.value,
  });

  final DateTime time;
  final String channel;
  final double value;

  factory Reading.fromJson(Map<String, dynamic> json) => Reading(
        time: _time(json['time']),
        channel: json['channel'] as String,
        value: (json['value'] as num).toDouble(),
      );
}

/// Parameter query untuk Riwayat dan Export CSV.
class ReadingQuery {
  const ReadingQuery({
    this.channel,
    this.channels = const <String>[],
    this.from,
    this.to,
    this.limit = 50,
    this.offset = 0,
  });

  final String? channel; // null = semua sensor
  final List<String> channels; // beberapa sensor sekaligus; kosong = tidak membatasi
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final int offset;

  ReadingQuery copyWith({int? limit, int? offset}) => ReadingQuery(
        channel: channel,
        channels: channels,
        from: from,
        to: to,
        limit: limit ?? this.limit,
        offset: offset ?? this.offset,
      );
}

class HistoryResult {
  const HistoryResult({
    required this.data,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<Reading> data;
  final int total;
  final int limit;
  final int offset;

  factory HistoryResult.fromJson(Map<String, dynamic> json) => HistoryResult(
        data: (json['data'] as List)
            .map((e) => Reading.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num).toInt(),
        limit: (json['limit'] as num).toInt(),
        offset: (json['offset'] as num).toInt(),
      );
}

/// Parameter query tabel Riwayat (satu baris per waktu, sensor jadi kolom).
class HistoryTableQuery {
  const HistoryTableQuery({
    required this.channels,
    this.from,
    this.to,
    this.limit = 50,
    this.offset = 0,
  });

  final List<String> channels;
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final int offset;
}

/// Satu sel tabel Riwayat. [changed] = true kalau nilai ini tercatat pada waktu itu;
/// false = nilai terakhir yang diketahui yang dibawa dari baris yang lebih lama.
class HistoryCell {
  const HistoryCell({required this.value, required this.changed});

  final double? value; // null = sensor belum pernah mengirim
  final bool changed;

  factory HistoryCell.fromJson(Map<String, dynamic> json) => HistoryCell(
        value: (json['value'] as num?)?.toDouble(),
        changed: json['changed'] == true,
      );
}

class HistoryRow {
  const HistoryRow({required this.time, required this.cells});

  final DateTime time;
  final Map<String, HistoryCell> cells;

  factory HistoryRow.fromJson(Map<String, dynamic> json) => HistoryRow(
        time: _time(json['time']),
        cells: (json['cells'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, HistoryCell.fromJson(v as Map<String, dynamic>)),
        ),
      );
}

class HistoryTable {
  const HistoryTable({
    required this.data,
    required this.channels,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<HistoryRow> data;
  final List<String> channels; // urutan kolom
  final int total; // jumlah baris (waktu) pada filter ini
  final int limit;
  final int offset;

  factory HistoryTable.fromJson(Map<String, dynamic> json) => HistoryTable(
        data: (json['data'] as List)
            .map((e) => HistoryRow.fromJson(e as Map<String, dynamic>))
            .toList(),
        channels: (json['channels'] as List).map((e) => e as String).toList(),
        total: (json['total'] as num).toInt(),
        limit: (json['limit'] as num).toInt(),
        offset: (json['offset'] as num).toInt(),
      );
}

/// Satu titik grafik (per jam atau per hari).
class StatPoint {
  const StatPoint({
    required this.time,
    required this.avg,
    required this.min,
    required this.max,
    required this.count,
  });

  final DateTime time;
  final double avg;
  final double min;
  final double max;
  final int count;

  factory StatPoint.fromJson(Map<String, dynamic> json) => StatPoint(
        time: _time(json['time']),
        avg: (json['avg'] as num).toDouble(),
        min: (json['min'] as num).toDouble(),
        max: (json['max'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
      );
}

class StatSummary {
  const StatSummary({
    required this.avg,
    required this.min,
    required this.max,
    required this.count,
  });

  final double avg;
  final double min;
  final double max;
  final int count;

  factory StatSummary.fromJson(Map<String, dynamic> json) => StatSummary(
        avg: (json['avg'] as num).toDouble(),
        min: (json['min'] as num).toDouble(),
        max: (json['max'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
      );
}

class StatsResult {
  const StatsResult({
    required this.channel,
    required this.interval,
    required this.from,
    required this.to,
    required this.summary,
    required this.points,
  });

  final String channel;
  final String interval; // 'hour' | 'day'
  final DateTime from;
  final DateTime to;
  final StatSummary summary;
  final List<StatPoint> points;

  factory StatsResult.fromJson(Map<String, dynamic> json) => StatsResult(
        channel: json['channel'] as String,
        interval: json['interval'] as String,
        from: _time(json['from']),
        to: _time(json['to']),
        summary: StatSummary.fromJson(json['summary'] as Map<String, dynamic>),
        points: (json['points'] as List)
            .map((e) => StatPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Kondisi terkini box dari MQTT (realtime). Dipakai Dashboard dan Visual.
class LiveSnapshot {
  const LiveSnapshot({
    this.suhuAtas,
    this.suhuKiri,
    this.suhuKanan,
    this.suhuBawah,
    this.gas,
    this.berat,
    this.cooling,
    this.mqttConnected = false,
    this.sensorOnline = false,
    this.coolingOnline = false,
    this.updatedAt,
  });

  static const LiveSnapshot empty = LiveSnapshot();

  final double? suhuAtas; // posisi 2
  final double? suhuKiri; // posisi 4
  final double? suhuKanan; // posisi 6
  final double? suhuBawah; // posisi 8
  final double? gas;
  final double? berat;
  final CoolingStatus? cooling;
  final bool mqttConnected;
  final bool sensorOnline; // Device 1
  final bool coolingOnline; // Device 2
  final DateTime? updatedAt;

  /// Rata-rata dari suhu yang tersedia (null kalau belum ada data).
  double? get suhuRata {
    final temps = <double>[
      ?suhuAtas,
      ?suhuKiri,
      ?suhuKanan,
      ?suhuBawah,
    ];
    if (temps.isEmpty) return null;
    return temps.reduce((a, b) => a + b) / temps.length;
  }

  /// Nilai null berarti "pertahankan nilai lama".
  LiveSnapshot copyWith({
    double? suhuAtas,
    double? suhuKiri,
    double? suhuKanan,
    double? suhuBawah,
    double? gas,
    double? berat,
    CoolingStatus? cooling,
    bool? mqttConnected,
    bool? sensorOnline,
    bool? coolingOnline,
    DateTime? updatedAt,
  }) =>
      LiveSnapshot(
        suhuAtas: suhuAtas ?? this.suhuAtas,
        suhuKiri: suhuKiri ?? this.suhuKiri,
        suhuKanan: suhuKanan ?? this.suhuKanan,
        suhuBawah: suhuBawah ?? this.suhuBawah,
        gas: gas ?? this.gas,
        berat: berat ?? this.berat,
        cooling: cooling ?? this.cooling,
        mqttConnected: mqttConnected ?? this.mqttConnected,
        sensorOnline: sensorOnline ?? this.sensorOnline,
        coolingOnline: coolingOnline ?? this.coolingOnline,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
