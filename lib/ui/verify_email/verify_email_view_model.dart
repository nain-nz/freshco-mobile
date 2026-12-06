import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class VerifyEmailViewModel extends ChangeNotifier with SafeNotifier {
  VerifyEmailViewModel({required this.authRepository, required this.email}) {
    _startCountdown();
  }

  final AuthRepository authRepository;
  final String email;

  bool loading = false;
  String? error;
  String? info;
  int secondsLeft = 0;
  Timer? _timer;

  bool get canResend => secondsLeft == 0 && !loading;

  void _startCountdown() {
    secondsLeft = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      secondsLeft = secondsLeft > 0 ? secondsLeft - 1 : 0;
      if (secondsLeft == 0) t.cancel();
      notifyListeners();
    });
  }

  /// true kalau kode benar (user langsung masuk).
  Future<bool> verify(String code) async {
    loading = true;
    error = null;
    info = null;
    notifyListeners();
    try {
      await authRepository.verifyEmail(email, code.trim());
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

  Future<void> resend() async {
    if (!canResend) return;
    loading = true;
    error = null;
    info = null;
    notifyListeners();
    try {
      await authRepository.resendOtp(email);
      info = 'Kode baru sudah dikirim';
      _startCountdown();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal mengirim ulang kode';
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
