import 'package:dashboard/data/models/product.dart';

class User {
  const User({
    required this.id,
    required this.username,
    required this.email,
    this.emailVerified = false,
    this.role = 'user',
    this.phone,
    this.birthDate,
    this.address,
    this.birthDateLockedUntil,
    this.createdAt,
  });

  final int id;
  final String username;
  final String email;

  final bool emailVerified;

  /// 'user' atau 'admin'.
  final String role;

  /// Data diri; null = belum diisi (akun lama).
  final String? phone;
  final DateTime? birthDate;
  final String? address;

  /// Tanggal lahir baru boleh diubah lagi setelah waktu ini (seminggu sejak perubahan
  /// terakhir). null = boleh diubah.
  final DateTime? birthDateLockedUntil;
  final DateTime? createdAt;

  bool get isAdmin => role == 'admin';

  /// true selama tanggal lahir belum boleh diubah.
  bool get birthDateLocked =>
      birthDateLockedUntil != null && birthDateLockedUntil!.isAfter(DateTime.now());

  /// Nomor HP, tanggal lahir, dan alamat sudah lengkap.
  bool get hasDetails =>
      (phone ?? '').isNotEmpty && birthDate != null && (address ?? '').isNotEmpty;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num).toInt(),
        username: json['username'] as String,
        email: json['email'] as String,
        emailVerified: (json['email_verified'] as bool?) ?? false,
        role: (json['role'] as String?) ?? 'user',
        phone: json['phone'] as String?,
        birthDate: json['birth_date'] == null
            ? null
            : DateTime.parse(json['birth_date'] as String),
        address: json['address'] as String?,
        birthDateLockedUntil: json['birth_date_locked_until'] == null
            ? null
            : DateTime.parse(json['birth_date_locked_until'] as String).toLocal(),
        createdAt: json['created_at'] == null
            ? null
            : DateTime.parse(json['created_at'] as String).toLocal(),
      );
}

/// Baris di tabel pengguna admin.
class AdminUser {
  const AdminUser({required this.user, required this.productCount});

  final User user;
  final int productCount;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        user: User.fromJson(json),
        productCount: ((json['product_count'] as num?) ?? 0).toInt(),
      );
}

/// Produk milik satu user (di detail pengguna admin).
class UserProduct {
  const UserProduct({
    required this.id,
    required this.serial,
    required this.status,
  });

  final int id;
  final String serial;
  final String status;

  factory UserProduct.fromJson(Map<String, dynamic> json) => UserProduct(
        id: (json['id'] as num).toInt(),
        serial: json['serial'] as String,
        status: json['status'] as String,
      );
}

class AdminUserDetail {
  const AdminUserDetail({required this.user, required this.products});

  final User user;
  final List<UserProduct> products;

  factory AdminUserDetail.fromJson(Map<String, dynamic> json) => AdminUserDetail(
        user: User.fromJson(json),
        products: ((json['products'] as List?) ?? const [])
            .map((e) => UserProduct.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Respons login dan verifikasi email: token JWT + data user.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final User user;

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
        token: json['token'] as String,
        user: User.fromJson(json['user'] as Map<String, dynamic>),
      );
}

/// Respons register: akun dibuat, kode OTP dikirim ke email (belum ada token).
class RegisterResult {
  const RegisterResult({required this.email, required this.message});

  final String email;
  final String message;

  factory RegisterResult.fromJson(Map<String, dynamic> json) => RegisterResult(
        email: json['email'] as String,
        message: (json['message'] as String?) ?? '',
      );
}

/// Respons GET /me: user + produk miliknya (null kalau belum punya).
class MeResult {
  const MeResult({required this.user, this.product});

  final User user;
  final ProductInfo? product;

  factory MeResult.fromJson(Map<String, dynamic> json) => MeResult(
        user: User.fromJson(json['user'] as Map<String, dynamic>),
        product: json['product'] == null
            ? null
            : ProductInfo.fromJson(json['product'] as Map<String, dynamic>),
      );
}
