import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class AdminUserViewModel extends ChangeNotifier with SafeNotifier {
  AdminUserViewModel({required this.productRepository, required this.userId}) {
    load();
  }

  final ProductRepository productRepository;
  final int userId;

  AdminUserDetail? detail;
  bool loading = true;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      detail = await productRepository.adminUser(userId);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat pengguna';
    }
    loading = false;
    notifyListeners();
  }
}
