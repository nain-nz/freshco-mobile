import 'package:flutter/foundation.dart';

/// Konstanta aplikasi: nama, alamat default, topic MQTT, nama channel,
/// dan kunci penyimpanan lokal.
class AppConstants {
  /// Ganti di sini kalau nama aplikasi sudah fix.
  static const String appName = 'FreshCo';

  /// File logo (SVG). Letakkan di assets/images/logo.svg
  static const String logoAsset = 'assets/images/logo.png';

  /// Backend di VPS lewat domain (Cloudflare Tunnel).
  /// Bisa juga diubah lewat halaman Setting.
  static const String defaultApiBaseUrl = 'https://api.freshco.web.id';
  /// Broker di VPS. Web lewat WebSocket via Cloudflare Tunnel (wss, port 443),
  /// HP/desktop lewat MQTT TCP langsung ke IP VPS (port 1883).
  static String get defaultMqttHost =>
      kIsWeb ? 'wss://mqtt.freshco.web.id' : '31.59.119.236';
  /// Akun broker MQTT untuk aplikasi (read-only, subscribe freshco/+/#).
  static const String mqttUsername = 'app';
  // Ganti dengan password akun 'app' di broker. Jangan commit password asli.
  static const String mqttPassword = 'freshco#KEL1';

  /// Web: MQTT lewat WebSocket (wss, 443). HP: MQTT TCP (1883).
  static int get defaultMqttPort => kIsWeb ? 443 : 1883;

  static const Duration apiTimeout = Duration(seconds: 10);
}

/// Topic MQTT: freshco/{serial}/jenis. Serial = ID produk (dibuat admin),
/// jadi tiap box punya topic sendiri. Harus sama dengan backend dan script dummy.
class MqttTopics {
  static const String suhu = 'sensor/suhu';
  static const String gas = 'sensor/gas';
  static const String berat = 'sensor/berat';
  static const String coolingStatus = 'cooling/status';
  static const String device1Online = 'device1/online';
  static const String device2Online = 'device2/online';

  /// Jenis topic yang di-subscribe aplikasi (realtime). Aplikasi tidak publish:
  /// perintah kontrol lewat REST, lalu backend yang mengirim ke box.
  static const List<String> kinds = <String>[
    suhu,
    gas,
    berat,
    coolingStatus,
    device1Online,
    device2Online,
  ];

  static String prefix(String serial) => 'freshco/$serial/';

  /// Topic lengkap untuk satu produk.
  static List<String> subscribed(String serial) =>
      <String>[for (final k in kinds) '${prefix(serial)}$k'];

  /// Mengambil jenis topic dari topic lengkap (null kalau bukan milik serial ini).
  static String? kindOf(String serial, String topic) {
    final p = prefix(serial);
    return topic.startsWith(p) ? topic.substring(p.length) : null;
  }
}

/// Nama channel (sama dengan tabel `channels` di database).
/// Posisi sensor suhu pada grid 3x3 (nomor dari kiri-atas ke kanan-bawah):
/// atas = 2, kiri = 4, kanan = 6, bawah = 8 (dekat Peltier).
class ChannelNames {
  static const String suhuAtas = 'suhu_atas';
  static const String suhuKiri = 'suhu_kiri';
  static const String suhuKanan = 'suhu_kanan';
  static const String suhuBawah = 'suhu_bawah';
  static const String gas = 'gas';
  static const String berat = 'berat';
  static const String peltier = 'peltier';
  static const String fan = 'fan';

  static const List<String> temps = <String>[
    suhuAtas,
    suhuKiri,
    suhuKanan,
    suhuBawah,
  ];

  /// Channel sensor (untuk filter Riwayat dan Grafik).
  static const List<String> sensors = <String>[
    suhuAtas,
    suhuKiri,
    suhuKanan,
    suhuBawah,
    gas,
    berat,
  ];

  static String label(String name) {
    switch (name) {
      case suhuAtas:
        return 'Suhu atas';
      case suhuKiri:
        return 'Suhu kiri';
      case suhuKanan:
        return 'Suhu kanan';
      case suhuBawah:
        return 'Suhu bawah';
      case gas:
        return 'Gas';
      case berat:
        return 'Berat';
      case peltier:
        return 'Peltier';
      case fan:
        return 'Fan';
      default:
        return name;
    }
  }

  static String unit(String name) {
    switch (name) {
      case suhuAtas:
      case suhuKiri:
      case suhuKanan:
      case suhuBawah:
        return '°C';
      case gas:
        return 'ADC';
      case berat:
        return 'g';
      default:
        return '';
    }
  }
}

/// Tipe alert dari backend.
class AlertTypes {
  static const String gasTinggi = 'gas_tinggi';
  static const String beratRendah = 'berat_rendah'; // lama, sebelum acuan+toleransi
  static const String suhuTinggi = 'suhu_tinggi';
  static const String beratBerkurang = 'berat_berkurang';
  static const String beratBertambah = 'berat_bertambah';
}

/// Kunci SharedPreferences.
class StorageKeys {
  static const String token = 'auth_token';
  static const String apiBaseUrl = 'api_base_url';
  static const String mqttHost = 'mqtt_host';
  static const String mqttPort = 'mqtt_port';
  static const String themeMode = 'theme_mode';
  static const String notifications = 'notifications';
}
