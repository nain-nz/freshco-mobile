import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

enum LoginOutcome { success, needsVerification, failed }

class LoginViewModel extends ChangeNotifier with SafeNotifier {
  LoginViewModel({required this.authRepository});

  final AuthRepository authRepository;

  bool loading = false;
  String? error;

  Future<LoginOutcome> login(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await authRepository.login(email.trim(), password);
      return LoginOutcome.success;
    } on ApiException catch (e) {
      if (e.code == 'email_not_verified') return LoginOutcome.needsVerification;
      error = e.message;
      return LoginOutcome.failed;
    } catch (_) {
      error = 'Terjadi kesalahan, coba lagi';
      return LoginOutcome.failed;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
