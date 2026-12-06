import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/repositories/alert_repository.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';
import 'package:dashboard/data/repositories/setting_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Hasil satu aksi. Pesan kosong dengan [ok] true = berhasil tanpa perlu diberi tahu.
class ActionResult {
  const ActionResult(this.ok, this.message);

  final bool ok;
  final String message;

  /// Perlu ditampilkan ke pengguna (gagal, atau berhasil dengan catatan).
  bool get shouldNotify => !ok || message.isNotEmpty;
}

class SettingsViewModel extends ChangeNotifier with SafeNotifier {
  SettingsViewModel({
    required this.settingRepository,
    required this.authRepository,
    required this.sensorRepository,
    required this.alertRepository,
  }) {
    live = sensorRepository.live;
    _sub = sensorRepository.liveStream.listen((s) {
      live = s;
      notifyListeners();
    });
  }

  final SettingRepository settingRepository;
  final AuthRepository authRepository;
  final SensorRepository sensorRepository;
  final AlertRepository alertRepository;

  AppSettings? settings;
  LiveSnapshot live = LiveSnapshot.empty;
  bool loading = true;
  String? error;

  /// Jumlah alert belum dibaca (titik merah di lonceng header).
  int unreadCount = 0;

  StreamSubscription<LiveSnapshot>? _sub;
  int _inflight = 0;

  User? get user => authRepository.currentUser;

  /// Produk milik user (serial, status, role owner/member).
  ProductInfo? get product => authRepository.currentProduct;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      settings = await settingRepository.getSettings();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat pengaturan';
    }
    loading = false;
    notifyListeners();
    refreshUnread();
  }

  Future<void> refreshUnread() async {
    try {
      unreadCount = await alertRepository.unreadCount();
      notifyListeners();
    } catch (_) {
      // lonceng hanya pelengkap
    }
  }

  /// Menyimpan satu atau beberapa pengaturan langsung. Tampilan diubah lebih dulu
  /// (optimistis); kalau gagal, hanya kolom yang diubah dikembalikan ke nilai semula.
  Future<ActionResult> update({
    double? tempThresholdC,
    double? gasThreshold,
    double? weightToleranceG,
    bool? alertTempEnabled,
    bool? alertGasEnabled,
    bool? alertWeightDownEnabled,
    bool? alertWeightUpEnabled,
    bool? peltierEnabled,
    bool? fanEnabled,
  }) async {
    final prev = settings;
    if (prev == null) return const ActionResult(false, 'Pengaturan belum dimuat');

    settings = prev.copyWith(
      tempThresholdC: tempThresholdC,
      gasThreshold: gasThreshold,
      weightToleranceG: weightToleranceG,
      alertTempEnabled: alertTempEnabled,
      alertGasEnabled: alertGasEnabled,
      alertWeightDownEnabled: alertWeightDownEnabled,
      alertWeightUpEnabled: alertWeightUpEnabled,
      peltierEnabled: peltierEnabled,
      fanEnabled: fanEnabled,
    );
    notifyListeners();

    void revert() {
      final cur = settings;
      if (cur == null) return;
      settings = cur.copyWith(
        tempThresholdC: tempThresholdC == null ? null : prev.tempThresholdC,
        gasThreshold: gasThreshold == null ? null : prev.gasThreshold,
        weightToleranceG: weightToleranceG == null ? null : prev.weightToleranceG,
        alertTempEnabled: alertTempEnabled == null ? null : prev.alertTempEnabled,
        alertGasEnabled: alertGasEnabled == null ? null : prev.alertGasEnabled,
        alertWeightDownEnabled:
            alertWeightDownEnabled == null ? null : prev.alertWeightDownEnabled,
        alertWeightUpEnabled: alertWeightUpEnabled == null ? null : prev.alertWeightUpEnabled,
        peltierEnabled: peltierEnabled == null ? null : prev.peltierEnabled,
        fanEnabled: fanEnabled == null ? null : prev.fanEnabled,
      );
    }

    _inflight++;
    try {
      final r = await settingRepository.updateSettings(
        tempThresholdC: tempThresholdC,
        gasThreshold: gasThreshold,
        weightToleranceG: weightToleranceG,
          alertTempEnabled: alertTempEnabled,
        alertGasEnabled: alertGasEnabled,
        alertWeightDownEnabled: alertWeightDownEnabled,
        alertWeightUpEnabled: alertWeightUpEnabled,
        peltierEnabled: peltierEnabled,
        fanEnabled: fanEnabled,
        );
      // permintaan terakhir yang selesai: samakan dengan nilai dari server
      if (_inflight == 1) settings = r.settings;
      return r.synced
          ? const ActionResult(true, '')
          : const ActionResult(true, 'Tersimpan, tapi belum terkirim ke box');
    } on ApiException catch (e) {
      revert();
      return ActionResult(false, e.message);
    } catch (_) {
      revert();
      return const ActionResult(false, 'Gagal menyimpan');
    } finally {
      _inflight--;
      notifyListeners();
    }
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
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await sensorRepository.disconnectRealtime();
    await authRepository.logout();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
