import 'package:flutter/material.dart';

import 'package:dashboard/data/services/local_storage_service.dart';

/// Kunci untuk menampilkan SnackBar dari luar widget (notifikasi alert).
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Preferensi yang disimpan di HP: tema dan notifikasi alert.
class AppPrefs {
  AppPrefs._();

  static final AppPrefs instance = AppPrefs._();

  final LocalStorageService _storage = LocalStorageService();

  /// Tema bawaan: terang (tidak mengikuti sistem). User tetap bisa menggantinya di Setting.
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);
  final ValueNotifier<bool> notifications = ValueNotifier<bool>(true);

  /// Dipanggil sekali di main() sebelum runApp.
  Future<void> load() async {
    themeMode.value = await _storage.loadThemeMode();
    notifications.value = await _storage.loadNotifications();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _storage.saveThemeMode(mode);
  }

  Future<void> setNotifications(bool on) async {
    notifications.value = on;
    await _storage.saveNotifications(on);
  }
}
