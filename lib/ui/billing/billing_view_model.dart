import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class BillingViewModel extends ChangeNotifier with SafeNotifier {
  BillingViewModel({required this.productRepository, required this.authRepository}) {
    load();
  }

  final ProductRepository productRepository;
  final AuthRepository authRepository;

  Billing? billing;
  bool loading = true;
  String? error;

  /// Produk sudah aktif (DP lunas dan tidak ditangguhkan).
  bool get unlocked => authRepository.currentProduct?.isActive ?? false;

  /// Tagihan yang boleh dibayar sekarang: yang belum lunas dengan urutan terkecil
  /// (tagihan dibayar berurutan).
  PaymentItem? get next {
    final b = billing;
    if (b == null) return null;
    for (final p in b.payments) {
      if (!p.isPaid) return p;
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      billing = await productRepository.billing();
      await authRepository.refreshUser(); // status produk bisa berubah setelah bayar
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat tagihan';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> logout() => authRepository.logout();
}
