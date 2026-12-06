import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/ui/settings/settings_view_model.dart' show ActionResult;

/// Halaman Profil: lihat data, edit (username + data diri sekaligus), ganti password.
class ProfileViewModel extends ChangeNotifier with SafeNotifier {
  ProfileViewModel({required this.authRepository});

  final AuthRepository authRepository;

  User? get user => authRepository.currentUser;

  bool saving = false;

  /// Simpan username + data diri. null = berhasil, selain itu pesan error.
  Future<String?> updateProfile({
    required String username,
    required String phone,
    required String birthDate, // YYYY-MM-DD
    required String address,
  }) async {
    saving = true;
    notifyListeners();
    try {
      await authRepository.updateProfile(
        username: username.trim(),
        phone: phone,
        birthDate: birthDate,
        address: address,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menyimpan profil';
    } finally {
      saving = false;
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
    saving = true;
    notifyListeners();
    try {
      await authRepository.changePassword(current, newPassword);
      return const ActionResult(true, 'Password diubah');
    } on ApiException catch (e) {
      return ActionResult(false, e.message);
    } catch (_) {
      return const ActionResult(false, 'Gagal mengubah password');
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
