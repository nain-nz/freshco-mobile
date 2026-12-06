import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/data/services/local_storage_service.dart';

class AuthRepository {
  AuthRepository({
    required ApiService api,
    required LocalStorageService storage,
  })  : _api = api,
        _storage = storage;

  final ApiService _api;
  final LocalStorageService _storage;

  User? _currentUser;
  User? get currentUser => _currentUser;

  ProductInfo? _currentProduct;

  /// Produk milik user (null = belum punya, atau user admin).
  ProductInfo? get currentProduct => _currentProduct;

  /// Token ada tapi server tidak terjangkau saat aplikasi dibuka: tetap dianggap login.
  bool _assumedLoggedIn = false;

  bool get isLoggedIn => _currentUser != null || _assumedLoggedIn;

  /// Dipakai saat pengecekan sesi kehabisan waktu tapi token masih ada.
  void assumeLoggedIn() => _assumedLoggedIn = true;

  void _apply(MeResult me) {
    _currentUser = me.user;
    _currentProduct = me.product;
    _assumedLoggedIn = false;
    _api.setProductId(me.product?.id);
  }

  void _clear() {
    _currentUser = null;
    _currentProduct = null;
    _assumedLoggedIn = false;
    _api.setProductId(null);
  }

  /// Halaman awal sesuai kondisi user dan produknya:
  /// admin, belum punya produk, tagihan (belum lunas / ditangguhkan), atau Dashboard.
  String get homeRoute {
    final u = _currentUser;
    if (u == null) return _assumedLoggedIn ? '/dashboard' : '/login';
    if (u.isAdmin) return '/admin';
    final p = _currentProduct;
    if (p == null) return '/onboarding';
    if (p.isActive) return '/dashboard';
    return '/billing';
  }

  /// Login memberi token + user; produknya diambil lewat GET /me.
  /// Bisa melempar ApiException dengan code `email_not_verified`.
  Future<User> login(String email, String password) async {
    final result = await _api.login(email, password);
    await _storage.saveToken(result.token);
    await refreshUser();
    return _currentUser ?? result.user;
  }

  /// Membuat akun dan mengirim OTP ke email. Belum login.
  Future<RegisterResult> register(
    String username,
    String email,
    String password, {
    required String phone,
    required String birthDate,
    required String address,
  }) =>
      _api.register(username, email, password,
          phone: phone, birthDate: birthDate, address: address);

  /// Memverifikasi OTP; kalau benar, user langsung masuk.
  Future<User> verifyEmail(String email, String code) async {
    final result = await _api.verifyEmail(email, code);
    await _storage.saveToken(result.token);
    await refreshUser();
    return _currentUser ?? result.user;
  }

  Future<void> resendOtp(String email) => _api.resendOtp(email);

  Future<void> forgotPassword(String email) => _api.forgotPassword(email);

  Future<void> resetPassword(String email, String code, String newPassword) =>
      _api.resetPassword(email, code, newPassword);

  Future<User> updateUsername(String username) async {
    final user = await _api.updateUsername(username);
    _currentUser = user;
    return user;
  }

  Future<User> updateDetails({
    required String phone,
    required String birthDate,
    required String address,
  }) async {
    final user = await _api.updateDetails(phone: phone, birthDate: birthDate, address: address);
    _currentUser = user;
    return user;
  }

  Future<User> updateProfile({
    required String username,
    required String phone,
    required String birthDate,
    required String address,
  }) async {
    final user = await _api.updateProfile(
        username: username, phone: phone, birthDate: birthDate, address: address);
    _currentUser = user;
    return user;
  }

  /// Token lama tidak berlaku lagi setelah password diganti, jadi token baru disimpan.
  Future<void> changePassword(String current, String newPassword) async {
    final token = await _api.changePassword(current, newPassword);
    await _storage.saveToken(token);
  }

  /// Mengambil ulang user + produk dari server (setelah klaim, bayar, dikunci, dsb).
  Future<User> refreshUser() async {
    final me = await _api.me();
    _apply(me);
    return me.user;
  }

  /// Klaim produk dengan kode dari stiker box (jadi owner).
  Future<void> claimProduct(String code) async {
    await _api.claimProduct(code);
    await refreshUser();
  }

  /// Dipakai Splash. Tidak ada token -> false. Token ditolak server (401) ->
  /// token dihapus, false. Server tidak terjangkau -> true (token masih ada;
  /// Dashboard tetap bisa dibuka dan menampilkan status offline).
  Future<bool> hasValidSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return false;
    try {
      _apply(await _api.me());
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _storage.clearToken();
        return false;
      }
      _assumedLoggedIn = true;
      return true;
    }
  }

  Future<void> logout() async {
    await _storage.clearToken();
    _clear();
  }
}
