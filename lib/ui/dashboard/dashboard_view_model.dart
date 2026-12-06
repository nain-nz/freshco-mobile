import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/repositories/alert_repository.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';
import 'package:dashboard/data/repositories/setting_repository.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/ui/settings/settings_view_model.dart' show ActionResult;

class DashboardViewModel extends ChangeNotifier with SafeNotifier {
  DashboardViewModel({
    required this.sensorRepository,
    required this.alertRepository,
    required this.settingRepository,
    required this.authRepository,
  }) {
    _init();
  }

  final SensorRepository sensorRepository;
  final AlertRepository alertRepository;
  final SettingRepository settingRepository;
  final AuthRepository authRepository;

  User? get user => authRepository.currentUser;

  LiveSnapshot live = LiveSnapshot.empty;
  AppSettings? settings;
  int unreadCount = 0;
  int? _lastUnread;

  /// Dipanggil saat jumlah alert belum dibaca bertambah (kalau notifikasi aktif).
  void Function(int unread)? onNewAlerts;
  bool loading = true;
  String? error;

  StreamSubscription<LiveSnapshot>? _sub;
  Timer? _timer;

  Future<void> _init() async {
    live = sensorRepository.live;
    _sub = sensorRepository.liveStream.listen((s) {
      live = s;
      notifyListeners();
    });
    // sambung ke broker di latar belakang; status tampil lewat live.mqttConnected
    unawaited(sensorRepository.connectRealtime());
    await refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      refreshUnread();
      _refreshSettings();
    });
  }

  /// Muat ulang nilai awal (REST), pengaturan, dan jumlah alert belum dibaca.
  Future<void> refresh() async {
    error = null;
    try {
      await Future.wait<void>([
        sensorRepository.seedLiveFromRest(),
        _loadSettings(),
        _loadUnread(),
      ]);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat data';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshUnread() async {
    try {
      await _loadUnread();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> reconnect() async {
    await sensorRepository.reconnectRealtime();
  }

  /// Dipanggil setelah kembali dari halaman Profil (nama di header bisa berubah).
  void refreshAccount() => notifyListeners();

  Future<ActionResult> updateUsername(String username) async {
    final name = username.trim();
    if (name.length < 3 || name.length > 50) {
      return const ActionResult(false, 'Username harus 3-50 karakter');
    }
    try {
      await authRepository.updateUsername(name);
      return const ActionResult(true, 'Username diubah');
    } on ApiException catch (e) {
      return ActionResult(false, e.message);
    } catch (_) {
      return const ActionResult(false, 'Gagal mengubah username');
    } finally {
      notifyListeners(); // nama di header ikut berubah
    }
  }

  /// Simpan data diri. null = berhasil, selain itu pesan error.
  Future<String?> updateDetails(String phone, String birthDate, String address) async {
    try {
      await authRepository.updateDetails(phone: phone, birthDate: birthDate, address: address);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menyimpan data diri';
    } finally {
      notifyListeners();
    }
  }

  Future<ActionResult> changePassword(String current, String newPassword) async {
    if (current.isEmpty) {
      return const ActionResult(false, 'Isi password saat ini');
    }
    if (newPassword.length < 6) {
      return const ActionResult(false, 'Password baru minimal 6 karakter');
    }
    try {
      await authRepository.changePassword(current, newPassword);
      return const ActionResult(true, 'Password diubah');
    } on ApiException catch (e) {
      return ActionResult(false, e.message);
    } catch (_) {
      return const ActionResult(false, 'Gagal mengubah password');
    } finally {
      notifyListeners(); // nama di header ikut berubah
    }
  }

  Future<void> logout() async {
    await sensorRepository.disconnectRealtime();
    await authRepository.logout();
  }

  /// Muat ulang pengaturan di latar belakang (bisa diubah dari tab Setting).
  Future<void> _refreshSettings() async {
    try {
      await _loadSettings();
      notifyListeners();
    } catch (_) {
      // pengaturan lama tetap dipakai
    }
  }

  Future<void> _loadSettings() async {
    settings = await settingRepository.getSettings();
  }

  Future<void> _loadUnread() async {
    final n = await alertRepository.unreadCount();
    if (_lastUnread != null && n > _lastUnread!) {
      onNewAlerts?.call(n);
    }
    _lastUnread = n;
    unreadCount = n;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
