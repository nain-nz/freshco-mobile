import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/core/time_range.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';
import 'package:dashboard/data/repositories/setting_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Grafik semua sensor sekaligus untuk satu filter waktu. Ketiga grafik berbagi satu
/// jendela waktu (from..to), jadi zoom di satu grafik berlaku untuk semuanya.
class ChartsViewModel extends ChangeNotifier with SafeNotifier {
  ChartsViewModel({required this.sensorRepository, this.settingRepository}) {
    load();
    _loadGasThreshold();
  }

  /// Jendela zoom tersempit.
  static const Duration minWindow = Duration(minutes: 30);

  final SensorRepository sensorRepository;
  final SettingRepository? settingRepository;

  /// Ambang alert gas (ADC) dari pengaturan backend; null kalau belum/gagal dimuat.
  double? gasThreshold;

  /// Filter waktu aktif (default: terakhir 24 jam).
  TimeFilter filter = TimeFilter.defaultFilter;

  /// Hasil per channel (suhu_atas, suhu_kiri, ..., gas, berat) untuk jendela yang tampil.
  final Map<String, StatsResult> results = <String, StatsResult>{};

  /// Nilai terbaru tiap channel (tidak berubah saat zoom ke waktu lampau).
  final Map<String, double> latest = <String, double>{};

  /// Rentang penuh dari filter, dan jendela yang sedang tampil (hasil zoom/geser).
  DateTime baseFrom = DateTime.now().subtract(const Duration(hours: 24));
  DateTime baseTo = DateTime.now();
  DateTime from = DateTime.now().subtract(const Duration(hours: 24));
  DateTime to = DateTime.now();
  String interval = 'hour';

  bool loading = false;
  String? error;
  int _token = 0; // jawaban lama diabaikan kalau filter/zoom keburu berganti
  Timer? _zoomTimer;

  bool get hasData => results.isNotEmpty;

  /// true kalau jendela lebih sempit dari rentang filter.
  bool get zoomed => from.isAfter(baseFrom) || to.isBefore(baseTo);

  @override
  void dispose() {
    _zoomTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGasThreshold() async {
    try {
      final s = await settingRepository?.getSettings();
      if (s == null) return;
      gasThreshold = s.gasThreshold;
      notifyListeners();
    } catch (_) {
      // garis batas hanya pelengkap; grafik tetap tampil tanpanya
    }
  }

  void applyFilter(TimeFilter value) {
    filter = value;
    load();
  }

  /// Mengambil data untuk jendela [f]..[t] dengan interval yang pas untuk lebarnya.
  /// Awal diundur satu bucket supaya garis bertangga punya nilai awal di tepi kiri.
  Future<({String bucket, List<StatsResult> list})> _fetch(DateTime f, DateTime t) async {
    final bucket = chartInterval(t.difference(f));
    final padded = f.subtract(intervalDuration(bucket));
    final list = await Future.wait(
      ChannelNames.sensors.map(
        (c) => sensorRepository.stats(channel: c, interval: bucket, from: padded, to: t),
      ),
    );
    return (bucket: bucket, list: list);
  }

  void _store(String bucket, List<StatsResult> list, {required bool updateLatest}) {
    interval = bucket;
    results
      ..clear()
      ..addEntries(<MapEntry<String, StatsResult>>[
        for (var i = 0; i < list.length; i++) MapEntry(ChannelNames.sensors[i], list[i]),
      ]);
    if (updateLatest) {
      latest.clear();
      for (final e in results.entries) {
        if (e.value.points.isNotEmpty) latest[e.key] = e.value.points.last.avg;
      }
    }
  }

  Future<void> load() async {
    _zoomTimer?.cancel();
    final token = ++_token;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = filter.resolve();
      final res = await _fetch(r.from, r.to);
      if (token != _token) return;
      baseFrom = r.from;
      baseTo = r.to;
      from = r.from;
      to = r.to;
      _store(res.bucket, res.list, updateLatest: true);
    } on ApiException catch (e) {
      if (token != _token) return;
      error = e.message;
      results.clear();
    } catch (_) {
      if (token != _token) return;
      error = 'Gagal memuat grafik';
      results.clear();
    }
    if (token != _token) return;
    loading = false;
    notifyListeners();
  }

  /// Zoom/geser: jendela baru [f]..[t] dibatasi ke rentang filter dan minimal
  /// [minWindow]. Tampilan langsung berubah; data yang lebih rapat diambil setelah
  /// gerakan berhenti sebentar.
  void setWindow(DateTime f, DateTime t) {
    if (loading) return;
    final baseSpan = baseTo.difference(baseFrom);
    final minSpan = baseSpan < minWindow ? baseSpan : minWindow;
    var span = t.difference(f);

    if (span >= baseSpan * 0.98) {
      f = baseFrom;
      t = baseTo;
    } else {
      if (span < minSpan) {
        final mid = f.add(span ~/ 2);
        f = mid.subtract(minSpan ~/ 2);
        t = f.add(minSpan);
        span = minSpan;
      }
      if (f.isBefore(baseFrom)) {
        f = baseFrom;
        t = f.add(span);
      }
      if (t.isAfter(baseTo)) {
        t = baseTo;
        f = t.subtract(span);
      }
    }
    if (f == from && t == to) return;
    from = f;
    to = t;
    notifyListeners();
    _zoomTimer?.cancel();
    _zoomTimer = Timer(const Duration(milliseconds: 350), _refine);
  }

  void resetZoom() {
    if (loading || !zoomed) return;
    from = baseFrom;
    to = baseTo;
    notifyListeners();
    _zoomTimer?.cancel();
    _refine();
  }

  /// Ambil ulang data untuk jendela yang sedang tampil. Gagal = data lama dipertahankan.
  Future<void> _refine() async {
    final token = ++_token;
    try {
      final res = await _fetch(from, to);
      if (token != _token) return;
      _store(res.bucket, res.list, updateLatest: !to.isBefore(baseTo));
      notifyListeners();
    } catch (_) {
      // tetap pakai data yang ada
    }
  }
}
