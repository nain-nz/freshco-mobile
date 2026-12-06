import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class ForgotPasswordViewModel extends ChangeNotifier with SafeNotifier {
  ForgotPasswordViewModel({required this.authRepository});

  final AuthRepository authRepository;

  bool loading = false;
  String? error;

  /// true kalau permintaan terkirim (server selalu menjawab sama, baik email
  /// terdaftar atau tidak).
  Future<bool> submit(String email) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await authRepository.forgotPassword(email.trim());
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
}
