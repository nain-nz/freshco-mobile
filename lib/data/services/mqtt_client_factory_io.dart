import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// HP / desktop: MQTT lewat TCP.
MqttClient createMqttClient(String host, String clientId, int port) =>
    MqttServerClient.withPort(host, clientId, port);
