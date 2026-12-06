import 'dart:async';
import 'dart:convert';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/data/models/channel.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/data/services/local_storage_service.dart';
import 'package:dashboard/data/services/mqtt_service.dart';

/// Data sensor: MQTT untuk realtime, REST untuk history dan statistik.
class SensorRepository {
  SensorRepository({
    required ApiService api,
    required MqttService mqtt,
    required LocalStorageService storage,
    required AuthRepository auth,
  })  : _api = api,
        _mqtt = mqtt,
        _storage = storage,
        _auth = auth {
    _mqtt.messages.listen(_onMessage);
    _mqtt.connection.listen(_onConnection);
  }

  final ApiService _api;
  final MqttService _mqtt;
  final LocalStorageService _storage;
  final AuthRepository _auth;

  /// Serial produk yang sedang dipantau (topic MQTT: freshco/{serial}/...).
  String? _serial;

  // ======================= realtime (MQTT) =======================

  LiveSnapshot _live = LiveSnapshot.empty;
  final StreamController<LiveSnapshot> _liveController =
      StreamController<LiveSnapshot>.broadcast();
  Future<bool>? _connecting;

  /// Kondisi terakhir (aman dibaca kapan saja, mis. saat tab Visual dibuka).
  LiveSnapshot get live => _live;
  Stream<LiveSnapshot> get liveStream => _liveController.stream;

  /// Aman dipanggil berulang; tidak membuat koneksi ganda.
  Future<bool> connectRealtime() {
    if (_mqtt.isConnected) return Future<bool>.value(true);
    return _connecting ??= _doConnect().whenComplete(() => _connecting = null);
  }

  /// Dipanggil setelah alamat broker diubah di Setting.
  Future<bool> reconnectRealtime() async {
    await _mqtt.disconnect();
    return connectRealtime();
  }

  /// Dipanggil saat logout.
  Future<void> disconnectRealtime() async {
    await _mqtt.disconnect();
    _update(LiveSnapshot.empty);
  }

  Future<bool> _doConnect() async {
    final serial = _auth.currentProduct?.serial;
    if (serial == null) return false; // belum punya produk: tidak ada topic
    _serial = serial;
    final cfg = await _storage.loadConfig();
    return _mqtt.connect(
      host: cfg.mqttHost,
      port: cfg.mqttPort,
      topics: MqttTopics.subscribed(serial),
      username: AppConstants.mqttUsername,
      password: AppConstants.mqttPassword,
    );
  }

  /// Mengisi nilai awal dari REST (nilai terakhir di database) untuk channel
  /// yang belum menerima data MQTT. Dipanggil Dashboard saat dibuka.
  Future<void> seedLiveFromRest() async {
    final readings = await _api.latest();
    var s = _live;
    for (final r in readings) {
      switch (r.channel) {
        case ChannelNames.suhuAtas:
          s = s.copyWith(suhuAtas: s.suhuAtas ?? r.value);
        case ChannelNames.suhuKiri:
          s = s.copyWith(suhuKiri: s.suhuKiri ?? r.value);
        case ChannelNames.suhuKanan:
          s = s.copyWith(suhuKanan: s.suhuKanan ?? r.value);
        case ChannelNames.suhuBawah:
          s = s.copyWith(suhuBawah: s.suhuBawah ?? r.value);
        case ChannelNames.gas:
          s = s.copyWith(gas: s.gas ?? r.value);
        case ChannelNames.berat:
          s = s.copyWith(berat: s.berat ?? r.value);
      }
    }
    _update(s);
  }

  void _update(LiveSnapshot snapshot) {
    _live = snapshot;
    if (!_liveController.isClosed) _liveController.add(snapshot);
  }

  void _onConnection(bool connected) {
    _update(connected
        ? _live.copyWith(mqttConnected: true)
        : _live.copyWith(
            mqttConnected: false,
            sensorOnline: false,
            coolingOnline: false,
          ));
  }

  void _onMessage(MqttEvent e) {
    final serial = _serial;
    if (serial == null) return;
    final kind = MqttTopics.kindOf(serial, e.topic);
    if (kind == null) return; // bukan topic produk ini
    try {
      final now = DateTime.now();
      switch (kind) {
        case MqttTopics.suhu:
          final j = jsonDecode(e.payload) as Map<String, dynamic>;
          _update(_live.copyWith(
            suhuAtas: _num(j['atas']),
            suhuKiri: _num(j['kiri']),
            suhuKanan: _num(j['kanan']),
            suhuBawah: _num(j['bawah']),
            updatedAt: now,
          ));
        case MqttTopics.gas:
          final j = jsonDecode(e.payload) as Map<String, dynamic>;
          _update(_live.copyWith(gas: _num(j['value']), updatedAt: now));
        case MqttTopics.berat:
          final j = jsonDecode(e.payload) as Map<String, dynamic>;
          _update(_live.copyWith(berat: _num(j['value']), updatedAt: now));
        case MqttTopics.coolingStatus:
          final j = jsonDecode(e.payload) as Map<String, dynamic>;
          _update(_live.copyWith(
            cooling: CoolingStatus.fromJson(j),
            updatedAt: now,
          ));
        case MqttTopics.device1Online:
          _update(_live.copyWith(sensorOnline: e.payload.trim() == '1'));
        case MqttTopics.device2Online:
          _update(_live.copyWith(coolingOnline: e.payload.trim() == '1'));
      }
    } catch (_) {
      // payload rusak: abaikan, jangan sampai aplikasi crash
    }
  }

  double? _num(dynamic v) => (v is num) ? v.toDouble() : null;

  // ======================= olahan (REST) =======================

  Future<List<Channel>> channels() => _api.channels();

  /// Nilai terakhir tiap channel, untuk mengisi Dashboard sebelum MQTT masuk.
  Future<List<Reading>> latest() => _api.latest();

  Future<HistoryResult> history(ReadingQuery query) => _api.readings(query);

  Future<HistoryTable> historyTable(HistoryTableQuery query) =>
      _api.readingsTable(query);

  Future<String> exportCsv(ReadingQuery query) => _api.exportCsv(query);

  Future<StatsResult> stats({
    required String channel,
    String interval = 'hour',
    DateTime? from,
    DateTime? to,
  }) =>
      _api.stats(channel: channel, interval: interval, from: from, to: to);
}
