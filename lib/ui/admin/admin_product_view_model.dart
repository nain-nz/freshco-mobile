import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class AdminProductViewModel extends ChangeNotifier with SafeNotifier {
  AdminProductViewModel({required this.productRepository, required this.productId}) {
    load();
  }

  final ProductRepository productRepository;
  final int productId;

  AdminProductDetail? detail;
  bool loading = true;
  bool busy = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      detail = await productRepository.adminProduct(productId);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat produk';
    }
    loading = false;
    notifyListeners();
  }

  Future<T?> _act<T>(Future<T> Function() action, String failMessage) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final r = await action();
      detail = await productRepository.adminProduct(productId);
      return r;
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } catch (_) {
      error = failMessage;
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Menerima pembayaran cash untuk satu tagihan. true kalau berhasil.
  Future<bool> confirmCash(PaymentItem p) async =>
      await _act<bool>(() async {
        await productRepository.adminConfirmCash(p.id);
        return true;
      }, 'Gagal mengonfirmasi pembayaran') ??
      false;

  /// Kode klaim baru (hanya produk yang belum diklaim). null kalau gagal.
  Future<String?> resetClaim() =>
      _act<String>(() => productRepository.adminResetClaim(productId), 'Gagal mereset kode klaim');

  /// Menghapus produk yang belum diklaim. true kalau berhasil.
  Future<bool> delete() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await productRepository.adminDeleteProduct(productId);
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Gagal menghapus produk';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> setStatus(String status) async =>
      await _act<bool>(() async {
        await productRepository.adminSetStatus(productId, status);
        return true;
      }, 'Gagal mengubah status') ??
      false;
}
