import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/data/models/alert.dart';
import 'package:dashboard/data/models/channel.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/data/services/local_storage_service.dart';

/// Error dari REST API dengan pesan yang siap ditampilkan ke user.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;

  /// Kode dari server, mis. email_not_verified, otp_invalid.
  final String? code;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Klien REST ke backend Go. Alamat server dibaca dari penyimpanan lokal
/// setiap request, jadi perubahan di halaman Setting langsung berlaku.
class ApiService {
  ApiService({required LocalStorageService storage, http.Client? client})
      : _storage = storage,
        _client = client ?? http.Client();

  final LocalStorageService _storage;
  final http.Client _client;

  /// Dipanggil saat server menjawab 401 untuk request yang butuh login
  /// (token kedaluwarsa). Diisi di router.dart untuk logout + ke halaman Login.
  void Function()? onUnauthorized;

  /// Dipanggil saat server menolak karena produk terkunci (belum lunas / ditangguhkan).
  void Function()? onProductLocked;

  int? _productId;

  /// Produk yang sedang dipakai (diisi AuthRepository setelah GET /me).
  /// Semua data sensor, alert, dan setting dibatasi ke produk ini.
  void setProductId(int? id) => _productId = id;

  String _pp(String path) {
    final id = _productId;
    if (id == null) throw const ApiException('Kamu belum punya produk');
    return '/products/$id$path';
  }

  // ======================= auth =======================

  Future<AuthResult> login(String email, String password) async {
    final res = await _send('POST', '/login',
        body: {'email': email, 'password': password}, auth: false);
    return AuthResult.fromJson(_json(res));
  }

  /// Akun dibuat dan kode OTP dikirim ke email. Belum ada token.
  Future<RegisterResult> register(
    String username,
    String email,
    String password, {
    required String phone,
    required String birthDate, // YYYY-MM-DD
    required String address,
  }) async {
    final res = await _send('POST', '/register',
        body: {
          'username': username,
          'email': email,
          'password': password,
          'phone': phone,
          'birth_date': birthDate,
          'address': address,
        },
        auth: false);
    return RegisterResult.fromJson(_json(res));
  }

  Future<AuthResult> verifyEmail(String email, String code) async {
    final res = await _send('POST', '/verify-email',
        body: {'email': email, 'code': code}, auth: false);
    return AuthResult.fromJson(_json(res));
  }

  Future<void> resendOtp(String email) async {
    await _send('POST', '/resend-otp', body: {'email': email}, auth: false);
  }

  Future<void> forgotPassword(String email) async {
    await _send('POST', '/forgot-password', body: {'email': email}, auth: false);
  }

  Future<void> resetPassword(String email, String code, String newPassword) async {
    await _send('POST', '/reset-password',
        body: {'email': email, 'code': code, 'new_password': newPassword},
        auth: false);
  }

  Future<MeResult> me() async {
    final res = await _send('GET', '/me');
    return MeResult.fromJson(_json(res));
  }

  Future<User> updateUsername(String username) async {
    final res = await _send('PUT', '/me', body: {'username': username});
    return User.fromJson(_json(res)['user'] as Map<String, dynamic>);
  }

  Future<User> updateDetails({
    required String phone,
    required String birthDate, // YYYY-MM-DD
    required String address,
  }) async {
    final res = await _send('PUT', '/me/details',
        body: {'phone': phone, 'birth_date': birthDate, 'address': address});
    return User.fromJson(_json(res)['user'] as Map<String, dynamic>);
  }

  /// Simpan username + data diri sekaligus. Tanggal lahir hanya bisa diubah seminggu
  /// sekali (server menjawab 400 dengan pesan tanggal buka kunci).
  Future<User> updateProfile({
    required String username,
    required String phone,
    required String birthDate, // YYYY-MM-DD
    required String address,
  }) async {
    final res = await _send('PUT', '/me/profile', body: {
      'username': username,
      'phone': phone,
      'birth_date': birthDate,
      'address': address,
    });
    return User.fromJson(_json(res)['user'] as Map<String, dynamic>);
  }

  /// Mengembalikan token baru: token lama tidak berlaku setelah password diganti.
  Future<String> changePassword(String current, String newPassword) async {
    final res = await _send('PUT', '/password',
        body: {'current_password': current, 'new_password': newPassword});
    return _json(res)['token'] as String;
  }

  // ======================= data sensor =======================

  Future<List<Channel>> channels() async {
    final res = await _send('GET', '/channels');
    return _list(_json(res)['data'], Channel.fromJson);
  }

  Future<List<Reading>> latest() async {
    final res = await _send('GET', _pp('/latest'));
    return _list(_json(res)['data'], Reading.fromJson);
  }

  Future<HistoryResult> readings(ReadingQuery q) async {
    final res = await _send('GET', _pp('/readings'), query: _queryOf(q, paging: true));
    return HistoryResult.fromJson(_json(res));
  }

  Future<HistoryTable> readingsTable(HistoryTableQuery q) async {
    final res = await _send('GET', _pp('/readings/table'), query: {
      if (q.channels.isNotEmpty) 'channels': q.channels.join(','),
      if (q.from != null) 'from': q.from!.toUtc().toIso8601String(),
      if (q.to != null) 'to': q.to!.toUtc().toIso8601String(),
      'limit': '${q.limit}',
      'offset': '${q.offset}',
    });
    return HistoryTable.fromJson(_json(res));
  }

  /// Mengembalikan isi file CSV (teks).
  Future<String> exportCsv(ReadingQuery q) async {
    final res = await _send('GET', _pp('/readings/export'), query: _queryOf(q));
    return utf8.decode(res.bodyBytes);
  }

  Future<StatsResult> stats({
    required String channel,
    String interval = 'hour',
    DateTime? from,
    DateTime? to,
  }) async {
    final res = await _send('GET', _pp('/stats'), query: {
      'channel': channel,
      'interval': interval,
      if (from != null) 'from': from.toUtc().toIso8601String(),
      if (to != null) 'to': to.toUtc().toIso8601String(),
    });
    return StatsResult.fromJson(_json(res));
  }

  // ======================= alert =======================

  Future<List<Alert>> alerts({bool unreadOnly = false, int limit = 50}) async {
    final res = await _send('GET', _pp('/alerts'), query: {
      if (unreadOnly) 'unread': 'true',
      'limit': '$limit',
    });
    return _list(_json(res)['data'], Alert.fromJson);
  }

  Future<int> unreadCount() async {
    final res = await _send('GET', _pp('/alerts/unread-count'));
    return (_json(res)['count'] as num).toInt();
  }

  Future<void> ackAlert(int id) async {
    await _send('PATCH', _pp('/alerts/$id/ack'));
  }

  Future<void> ackAllAlerts() async {
    await _send('POST', _pp('/alerts/ack-all'));
  }

  /// Menghapus beberapa alert sekaligus. Mengembalikan jumlah yang terhapus.
  Future<int> deleteAlerts(List<int> ids) async {
    final res = await _send('POST', _pp('/alerts/delete'), body: {'ids': ids});
    return (_json(res)['deleted'] as num?)?.toInt() ?? ids.length;
  }

  // ======================= setting =======================

  Future<AppSettings> getSettings() async {
    final res = await _send('GET', _pp('/settings'));
    return AppSettings.fromJson(_json(res));
  }

  /// Hanya field yang diisi (tidak null) yang dikirim.
  Future<UpdateSettingsResult> updateSettings({
    double? tempThresholdC,
    double? gasThreshold,
    double? weightToleranceG,
    bool? alertTempEnabled,
    bool? alertGasEnabled,
    bool? alertWeightDownEnabled,
    bool? alertWeightUpEnabled,
    bool? peltierEnabled,
    bool? fanEnabled,
  }) async {
    final res = await _send('PUT', _pp('/settings'), body: {
      'temp_threshold_c': ?tempThresholdC,
      'gas_threshold': ?gasThreshold,
      'weight_tolerance_g': ?weightToleranceG,
      'alert_temp_enabled': ?alertTempEnabled,
      'alert_gas_enabled': ?alertGasEnabled,
      'alert_weight_down_enabled': ?alertWeightDownEnabled,
      'alert_weight_up_enabled': ?alertWeightUpEnabled,
      'peltier_enabled': ?peltierEnabled,
      'fan_enabled': ?fanEnabled,
    });
    return UpdateSettingsResult.fromJson(_json(res));
  }

  // ======================= produk dan tagihan =======================

  /// Klaim produk dengan kode dari stiker box; user menjadi owner.
  Future<ProductInfo> claimProduct(String code) async {
    final res = await _send('POST', '/products/claim', body: {'code': code});
    return ProductInfo.fromJson(_json(res)['product'] as Map<String, dynamic>);
  }

  /// Tagihan produk. Server membuat tagihan otomatis untuk produk yang baru diklaim.
  Future<Billing> billing() async {
    final res = await _send('GET', _pp('/billing'));
    return Billing.fromJson(_json(res));
  }

  /// Meminta QRIS untuk satu tagihan. QR yang masih berlaku dikembalikan lagi.
  Future<QrisPayment> payInvoice(int paymentId) async {
    final res = await _send('POST', _pp('/payments/$paymentId/pay'));
    return QrisPayment.fromJson(_json(res));
  }

  /// Menanyakan status tagihan ke server; mengembalikan status terbaru.
  Future<String> checkPayment(int paymentId) async {
    final res = await _send('POST', _pp('/payments/$paymentId/check'));
    return _json(res)['status'] as String;
  }

  // ======================= admin =======================

  Future<List<AdminProduct>> adminProducts({String query = ''}) async {
    final res = await _send('GET', '/admin/products',
        query: query.isEmpty ? null : {'q': query});
    return _list(_json(res)['data'], AdminProduct.fromJson);
  }

  Future<CreatedProduct> adminCreateProduct() async {
    final res = await _send('POST', '/admin/products');
    return CreatedProduct.fromJson(_json(res));
  }

  Future<AdminProductDetail> adminProduct(int id) async {
    final res = await _send('GET', '/admin/products/$id');
    return AdminProductDetail.fromJson(_json(res));
  }

  /// Kode klaim baru (hanya untuk produk yang belum diklaim).
  Future<String> adminResetClaim(int id) async {
    final res = await _send('POST', '/admin/products/$id/reset-claim');
    return _json(res)['claim_code'] as String;
  }

  Future<void> adminSetStatus(int id, String status) async {
    await _send('POST', '/admin/products/$id/status', body: {'status': status});
  }

  Future<void> adminConfirmCash(int paymentId) async {
    await _send('POST', '/admin/payments/$paymentId/confirm-cash');
  }

  /// Hanya produk yang belum diklaim.
  Future<void> adminDeleteProduct(int id) async {
    await _send('DELETE', '/admin/products/$id');
  }

  Future<List<AdminUser>> adminUsers({String query = ''}) async {
    final res = await _send('GET', '/admin/users',
        query: query.isEmpty ? null : {'q': query});
    return _list(_json(res)['data'], AdminUser.fromJson);
  }

  Future<AdminUserDetail> adminUser(int id) async {
    final res = await _send('GET', '/admin/users/$id');
    return AdminUserDetail.fromJson(_json(res));
  }

  // ======================= internal =======================

  Map<String, String> _queryOf(ReadingQuery q, {bool paging = false}) => {
        if (q.channel != null && q.channel!.isNotEmpty) 'channel': q.channel!,
        if (q.channels.isNotEmpty) 'channels': q.channels.join(','),
        if (q.from != null) 'from': q.from!.toUtc().toIso8601String(),
        if (q.to != null) 'to': q.to!.toUtc().toIso8601String(),
        if (paging) 'limit': '${q.limit}',
        if (paging) 'offset': '${q.offset}',
      };

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    try {
      final base = (await _storage.loadConfig())
          .apiBaseUrl
          .trim()
          .replaceAll(RegExp(r'/+$'), '');
      var uri = Uri.parse('$base/api$path');
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }

      final req = http.Request(method, uri)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Accept'] = 'application/json';
      if (auth) {
        final token = await _storage.getToken();
        if (token != null) req.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) req.body = jsonEncode(body);

      final streamed = await _client.send(req).timeout(AppConstants.apiTimeout);
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode >= 200 && res.statusCode < 300) return res;

      if (res.statusCode == 401 && auth) onUnauthorized?.call();
      final err = _parseError(res);
      if (res.statusCode == 403 && err.$2 == 'product_locked' && auth) {
        onProductLocked?.call();
      }
      throw ApiException(err.$1, statusCode: res.statusCode, code: err.$2);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Server tidak merespons, coba lagi');
    } on SocketException {
      throw const ApiException(
          'Tidak dapat terhubung ke server. Periksa alamat API di Setting.');
    } on http.ClientException {
      throw const ApiException(
          'Tidak dapat terhubung ke server. Periksa alamat API di Setting.');
    } on FormatException {
      throw const ApiException('Alamat API tidak valid');
    }
  }

  /// Mengembalikan (pesan, kode) dari respons error server.
  (String, String?) _parseError(http.Response res) {
    try {
      final j = jsonDecode(utf8.decode(res.bodyBytes));
      if (j is Map && j['error'] is String) {
        return (j['error'] as String, j['code'] as String?);
      }
    } catch (_) {}
    return ('Terjadi kesalahan (kode ${res.statusCode})', null);
  }

  Map<String, dynamic> _json(http.Response res) =>
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) =>
      (raw as List).map((e) => fromJson(e as Map<String, dynamic>)).toList();
}
