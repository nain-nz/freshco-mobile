import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

class AdminProductsViewModel extends ChangeNotifier with SafeNotifier {
  AdminProductsViewModel({required this.productRepository, required this.authRepository}) {
    load();
  }

  final ProductRepository productRepository;
  final AuthRepository authRepository;

  List<AdminProduct> products = const [];
  String query = '';

  /// Filter status; null = semua status.
  String? statusFilter;
  bool loading = true;
  bool creating = false;
  String? error;

  String get adminName => authRepository.currentUser?.username ?? '-';
  String get adminEmail => authRepository.currentUser?.email ?? '';

  /// Produk setelah filter status.
  List<AdminProduct> get filtered => statusFilter == null
      ? products
      : products.where((p) => p.status == statusFilter).toList();

  int countFor(String? status) =>
      status == null ? products.length : products.where((p) => p.status == status).length;

  void setStatusFilter(String? status) {
    statusFilter = status;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      products = await productRepository.adminProducts(query: query);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat produk';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> search(String q) {
    query = q.trim();
    return load();
  }

  /// Produk baru: serial + kode klaim (kode hanya tampil sekali). null kalau gagal.
  Future<CreatedProduct?> create() async {
    creating = true;
    error = null;
    notifyListeners();
    try {
      final created = await productRepository.adminCreateProduct();
      products = await productRepository.adminProducts(query: query);
      return created;
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } catch (_) {
      error = 'Gagal membuat produk';
      return null;
    } finally {
      creating = false;
      notifyListeners();
    }
  }

  /// Hapus produk yang belum diklaim. true kalau berhasil.
  Future<bool> delete(AdminProduct p) async {
    error = null;
    try {
      await productRepository.adminDeleteProduct(p.id);
      products = products.where((x) => x.id != p.id).toList();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Gagal menghapus produk';
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<void> logout() => authRepository.logout();
}
