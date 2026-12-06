import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';

import 'package:dashboard/data/services/mqtt_client_factory.dart';

/// Satu pesan MQTT mentah (topic + isi teks).
class MqttEvent {
  const MqttEvent(this.topic, this.payload);

  final String topic;
  final String payload;
}

/// Lapisan transport MQTT. Tidak tahu arti data; parsing dilakukan repository.
/// Di HP memakai TCP, di Chrome memakai WebSocket (dipilih otomatis).
class MqttService {
  MqttClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _updatesSub;

  final StreamController<MqttEvent> _messages =
      StreamController<MqttEvent>.broadcast();
  final StreamController<bool> _connection = StreamController<bool>.broadcast();

  bool _connected = false;

  bool get isConnected => _connected;
  Stream<MqttEvent> get messages => _messages.stream;
  Stream<bool> get connection => _connection.stream;

  /// Mengembalikan true kalau berhasil terhubung dan subscribe.
  Future<bool> connect({
    required String host,
    required int port,
    required List<String> topics,
    String? username,
    String? password,
  }) async {
    await disconnect();

    final prefix = kIsWeb ? 'freshco-web' : 'freshco-mobile';
    final clientId = '$prefix-${Random().nextInt(0xFFFFFF)}';
    final client = createMqttClient(host, clientId, port)
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..resubscribeOnAutoReconnect = true
      ..logging(on: false)
      ..onConnected = (() => _setConnected(true))
      ..onAutoReconnected = (() => _setConnected(true))
      ..onAutoReconnect = (() => _setConnected(false))
      ..onDisconnected = (() => _setConnected(false))
      ..connectionMessage =
          MqttConnectMessage().withClientIdentifier(clientId).startClean();

    try {
      await client.connect(
        (username == null || username.isEmpty) ? null : username,
        (password == null || password.isEmpty) ? null : password,
      );
    } catch (e) {
      debugPrint('[mqtt] gagal connect: $e');
      client.disconnect();
      return false;
    }

    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      client.disconnect();
      return false;
    }

    _client = client;
    // pasang listener dulu, supaya pesan retained setelah subscribe tidak terlewat
    _updatesSub = client.updates?.listen(_onUpdates);
    for (final topic in topics) {
      client.subscribe(topic, MqttQos.atLeastOnce);
    }
    _setConnected(true);
    return true;
  }

  Future<void> disconnect() async {
    await _updatesSub?.cancel();
    _updatesSub = null;
    _client?.disconnect();
    _client = null;
    _setConnected(false);
  }

  void dispose() {
    disconnect();
    _messages.close();
    _connection.close();
  }

  void _onUpdates(List<MqttReceivedMessage<MqttMessage>> events) {
    for (final e in events) {
      final msg = e.payload as MqttPublishMessage;
      final text = MqttPublishPayload.bytesToStringAsString(msg.payload.message);
      _messages.add(MqttEvent(e.topic, text));
    }
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!_connection.isClosed) _connection.add(value);
  }
}
