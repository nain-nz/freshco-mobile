import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';

/// Chrome: MQTT lewat WebSocket (broker harus punya listener websockets).
MqttClient createMqttClient(String host, String clientId, int port) {
  final url = (host.startsWith('ws://') || host.startsWith('wss://'))
      ? host
      : 'ws://$host';
  final client = MqttBrowserClient.withPort(url, clientId, port);
  client.websocketProtocols = MqttClientConstants.protocolsSingleDefault;
  return client;
}
