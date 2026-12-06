import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/csv_saver.dart';
import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/core/time_range.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Riwayat: tabel per waktu (satu baris = satu waktu, sensor jadi kolom), dengan
/// filter yang sama seperti Grafik ditambah pilihan komponen, dan paging per halaman.
class HistoryViewModel extends ChangeNotifier with SafeNotifier {
  HistoryViewModel({required this.sensorRepository}) {
    load();
  }

  static const int pageSize = 50;

  final SensorRepository sensorRepository;

  TimeFilter filter = TimeFilter.defaultFilter;
  Set<String> channels = {...ChannelNames.sensors};

  /// Urutan kolom dari server (mengikuti [channels]).
  List<String> columns = List<String>.of(ChannelNames.sensors);
  final List<HistoryRow> rows = <HistoryRow>[];
  int total = 0;
  int page = 0; // mulai dari 0
  bool loading = false;
  bool exporting = false;
  String? error;

  // Jendela waktu dibekukan selama berpindah halaman, supaya data baru yang masuk
  // tidak menggeser isi halaman.
  DateTime? _from;
  DateTime? _to;

  int get pageCount => total == 0 ? 1 : (total + pageSize - 1) ~/ pageSize;
  bool get hasPrev => page > 0;
  bool get hasNext => page + 1 < pageCount;
  bool get allChannels => channels.length == ChannelNames.sensors.length;

  /// Titik penanda di tombol filter: aktif kalau ada yang bukan default.
  bool get filterActive => !filter.isDefault || !allChannels;

  /// Nomor baris pertama dan terakhir yang tampil, mulai dari 1.
  int get firstRow => rows.isEmpty ? 0 : page * pageSize + 1;
  int get lastRow => rows.isEmpty ? 0 : page * pageSize + rows.length;

  List<String> get _orderedChannels =>
      [for (final c in ChannelNames.sensors) if (channels.contains(c)) c];

  void applyFilter(TimeFilter time, Set<String> selected) {
    filter = time;
    channels = {...selected};
    refresh();
  }

  /// Muat ulang dari halaman pertama dengan jendela waktu yang baru.
  Future<void> refresh() {
    page = 0;
    final w = filter.resolve();
    _from = w.from;
    _to = w.to;
    return load();
  }

  Future<void> goToPage(int target) {
    final p = target.clamp(0, pageCount - 1);
    if (p == page && rows.isNotEmpty) return Future<void>.value();
    page = p;
    return load();
  }

  Future<void> nextPage() => hasNext ? goToPage(page + 1) : Future<void>.value();

  Future<void> prevPage() => hasPrev ? goToPage(page - 1) : Future<void>.value();

  Future<void> load() async {
    if (_from == null || _to == null) {
      final w = filter.resolve();
      _from = w.from;
      _to = w.to;
    }
    loading = true;
    error = null;
    var overshoot = false;
    notifyListeners();
    try {
      final res = await sensorRepository.historyTable(
        HistoryTableQuery(
          channels: _orderedChannels,
          from: _from,
          to: _to,
          limit: pageSize,
          offset: page * pageSize,
        ),
      );
      rows
        ..clear()
        ..addAll(res.data);
      columns = res.channels;
      total = res.total;
      // halaman melewati data (misalnya data berkurang): kembali ke halaman terakhir
      overshoot = rows.isEmpty && total > 0 && page > 0;
    } on ApiException catch (e) {
      error = e.message;
      rows.clear();
      total = 0;
    } catch (_) {
      error = 'Gagal memuat riwayat';
      rows.clear();
      total = 0;
    }
    if (overshoot) {
      page = pageCount - 1;
      return load();
    }
    loading = false;
    notifyListeners();
  }

  /// Mengunduh CSV sesuai filter aktif lalu menyimpannya: di HP lewat share sheet,
  /// di browser sebagai unduhan langsung (lihat core/csv_saver.dart).
  Future<void> exportCsv() async {
    exporting = true;
    notifyListeners();
    try {
      final w = filter.resolve();
      final csv = await sensorRepository.exportCsv(
        ReadingQuery(
          // semua sensor dipilih: tanpa batas channel (sama seperti sebelumnya)
          channels: allChannels ? const <String>[] : _orderedChannels,
          from: w.from,
          to: w.to,
          limit: 0,
        ),
      );
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      await saveCsv(filename: 'riwayat_$stamp.csv', content: csv);
    } finally {
      exporting = false;
      notifyListeners();
    }
  }
}
