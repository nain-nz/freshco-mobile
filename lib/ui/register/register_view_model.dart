import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/ui/widgets/profile_fields.dart';

class RegisterViewModel extends ChangeNotifier with SafeNotifier {
  RegisterViewModel({required this.authRepository});

  final AuthRepository authRepository;

  bool loading = false;
  String? error;

  /// true kalau pendaftaran berhasil (langsung login).
  Future<bool> register(
    String username,
    String email,
    String password, {
    required String phone,
    required DateTime birthDate,
    required String address,
  }) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await authRepository.register(
        username.trim(),
        email.trim(),
        password,
        phone: phone.trim(),
        birthDate: formatApiDate(birthDate),
        address: address.trim(),
      );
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
