import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Tagihan produk dan fitur admin (semua lewat REST).
class ProductRepository {
  ProductRepository({required ApiService api}) : _api = api;

  final ApiService _api;

  // ---- tagihan ----
  Future<Billing> billing() => _api.billing();
  Future<QrisPayment> payInvoice(int paymentId) => _api.payInvoice(paymentId);
  Future<String> checkPayment(int paymentId) => _api.checkPayment(paymentId);

  // ---- admin ----
  Future<List<AdminProduct>> adminProducts({String query = ''}) =>
      _api.adminProducts(query: query);
  Future<CreatedProduct> adminCreateProduct() => _api.adminCreateProduct();
  Future<AdminProductDetail> adminProduct(int id) => _api.adminProduct(id);
  Future<String> adminResetClaim(int id) => _api.adminResetClaim(id);
  Future<void> adminSetStatus(int id, String status) => _api.adminSetStatus(id, status);
  Future<void> adminConfirmCash(int paymentId) => _api.adminConfirmCash(paymentId);
  Future<void> adminDeleteProduct(int id) => _api.adminDeleteProduct(id);
  Future<List<AdminUser>> adminUsers({String query = ''}) => _api.adminUsers(query: query);
  Future<AdminUserDetail> adminUser(int id) => _api.adminUser(id);
}
