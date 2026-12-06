import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Halaman Klaim: user memasukkan kode dari stiker box untuk mendapatkan produk.
class OnboardingViewModel extends ChangeNotifier with SafeNotifier {
  OnboardingViewModel({required this.authRepository});

  final AuthRepository authRepository;

  bool loading = false;
  String? error;

  /// Halaman tujuan setelah klaim berhasil.
  String get home => authRepository.homeRoute;

  Future<bool> claim(String code) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await authRepository.claimProduct(code);
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Terjadi kesalahan, coba lagi';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Future<void> logout() => authRepository.logout();
}
