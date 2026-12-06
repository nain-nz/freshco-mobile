import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Pilihan filter tabel pengguna.
enum UserFilter {
  all('Semua pengguna'),
  hasProduct('Punya produk'),
  noProduct('Belum punya produk'),
  incomplete('Data diri belum lengkap');

  const UserFilter(this.label);

  final String label;

  bool matches(AdminUser u) {
    switch (this) {
      case UserFilter.all:
        return true;
      case UserFilter.hasProduct:
        return u.productCount > 0;
      case UserFilter.noProduct:
        return u.productCount == 0;
      case UserFilter.incomplete:
        return !u.user.hasDetails;
    }
  }
}

class AdminUsersViewModel extends ChangeNotifier with SafeNotifier {
  AdminUsersViewModel({required this.productRepository}) {
    load();
  }

  final ProductRepository productRepository;

  List<AdminUser> users = const [];
  String query = '';
  UserFilter filter = UserFilter.all;
  bool loading = true;
  String? error;

  List<AdminUser> get filtered => users.where(filter.matches).toList();

  int countFor(UserFilter f) => users.where(f.matches).length;

  void setFilter(UserFilter f) {
    filter = f;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      users = await productRepository.adminUsers(query: query);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat pengguna';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> search(String q) {
    query = q.trim();
    return load();
  }
}
