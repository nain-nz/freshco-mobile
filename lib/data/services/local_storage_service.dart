import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/data/models/setting.dart';

/// Penyimpanan lokal HP: token login dan konfigurasi (alamat API/broker).
class LocalStorageService {
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ---- token ----
  Future<String?> getToken() async => (await _prefs).getString(StorageKeys.token);

  Future<void> saveToken(String token) async =>
      (await _prefs).setString(StorageKeys.token, token);

  Future<void> clearToken() async => (await _prefs).remove(StorageKeys.token);

  // ---- tampilan dan notifikasi ----
  /// Belum pernah dipilih user -> terang. Pilihan Gelap / Sistem yang sudah disimpan tetap dipakai.
  Future<ThemeMode> loadThemeMode() async {
    switch ((await _prefs).getString(StorageKeys.themeMode)) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async =>
      (await _prefs).setString(StorageKeys.themeMode, mode.name);

  Future<bool> loadNotifications() async =>
      (await _prefs).getBool(StorageKeys.notifications) ?? true;

  Future<void> saveNotifications(bool on) async =>
      (await _prefs).setBool(StorageKeys.notifications, on);

  // ---- konfigurasi ----
  Future<LocalConfig> loadConfig() async {
    final p = await _prefs;
    return LocalConfig(
      apiBaseUrl:
          p.getString(StorageKeys.apiBaseUrl) ?? AppConstants.defaultApiBaseUrl,
      mqttHost:
          p.getString(StorageKeys.mqttHost) ?? AppConstants.defaultMqttHost,
      mqttPort: p.getInt(StorageKeys.mqttPort) ?? AppConstants.defaultMqttPort,
    );
  }

  Future<void> saveConfig(LocalConfig config) async {
    final p = await _prefs;
    await p.setString(StorageKeys.apiBaseUrl, config.apiBaseUrl);
    await p.setString(StorageKeys.mqttHost, config.mqttHost);
    await p.setInt(StorageKeys.mqttPort, config.mqttPort);
  }
}
