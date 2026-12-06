/// Status produk (sama dengan backend).
class ProductStatus {
  static const String available = 'available';
  static const String pendingPayment = 'pending_payment';
  static const String active = 'active';
  static const String suspended = 'suspended';

  static String label(String s) {
    switch (s) {
      case available:
        return 'Belum diklaim';
      case pendingPayment:
        return 'Menunggu pembayaran';
      case active:
        return 'Aktif';
      case suspended:
        return 'Ditangguhkan';
      default:
        return s;
    }
  }
}

DateTime _t(dynamic v) => DateTime.parse(v as String).toLocal();
DateTime? _tn(dynamic v) => v == null ? null : _t(v);

/// Produk milik user yang sedang login (dari GET /me).
class ProductInfo {
  const ProductInfo({
    required this.id,
    required this.serial,
    required this.status,
  });

  final int id;
  final String serial; // ID produk, dipakai di topic MQTT
  final String status; // ProductStatus

  bool get isActive => status == ProductStatus.active;

  factory ProductInfo.fromJson(Map<String, dynamic> json) => ProductInfo(
        id: (json['id'] as num).toInt(),
        serial: json['serial'] as String,
        status: json['status'] as String,
      );
}

class OrderInfo {
  const OrderInfo({required this.id, required this.total});

  final int id;

  /// Harga produk (dibayar sekali lunas).
  final int total;

  factory OrderInfo.fromJson(Map<String, dynamic> json) => OrderInfo(
        id: (json['id'] as num).toInt(),
        total: (json['total'] as num).toInt(),
      );
}

class PaymentItem {
  const PaymentItem({
    required this.id,
    required this.seq,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.fee = 0,
    this.method,
    this.paidAt,
    this.qrExpiresAt,
  });

  final int id;
  final int seq; // 0 = pembayaran produk, 1..n = langganan bulanan
  final int amount; // total yang dibayar (sudah termasuk [fee])
  final int fee; // bagian langganan di dalam [amount]; 0 untuk pembayaran produk
  final DateTime dueDate;
  final String status; // pending | paid | expired | failed
  final String? method; // qris | cash
  final DateTime? paidAt;

  /// Batas waktu QR terakhir (null = belum pernah dibuat).
  final DateTime? qrExpiresAt;

  bool get isPaid => status == 'paid';

  /// Bagian harga produk (tanpa langganan).
  int get base => amount - fee;

  /// Tagihan langganan bulanan yang berdiri sendiri.
  bool get isSubscription => fee > 0 && base == 0;

  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// Nama tagihan: Pembayaran produk / Langganan bulan-tahun. Tagihan lama (dari sebelum
  /// DP dan cicilan dihapus) tetap tampil sebagai Cicilan n / Pelunasan.
  String get title {
    if (isSubscription) return 'Langganan ${_months[dueDate.month - 1]} ${dueDate.year}';
    if (seq == 0) return 'Pembayaran produk';
    return fee > 0 ? 'Cicilan $seq' : 'Pelunasan';
  }

  /// Sudah ada QR yang masih berlaku; membuka QR lagi menampilkan QR yang sama.
  bool get hasActiveQr =>
      status == 'pending' && qrExpiresAt != null && qrExpiresAt!.isAfter(DateTime.now());

  String get methodLabel {
    switch (method) {
      case 'qris':
        return 'QRIS';
      case 'cash':
        return 'Cash';
      default:
        return '-';
    }
  }

  String statusLabel() {
    switch (status) {
      case 'paid':
        return 'Lunas';
      case 'expired':
        return 'Kedaluwarsa';
      case 'failed':
        return 'Gagal';
      default:
        return 'Belum dibayar';
    }
  }

  factory PaymentItem.fromJson(Map<String, dynamic> json) => PaymentItem(
        id: (json['id'] as num).toInt(),
        seq: (json['seq'] as num).toInt(),
        amount: (json['amount'] as num).toInt(),
        fee: (json['fee'] as num?)?.toInt() ?? 0,
        dueDate: _t(json['due_date']),
        status: json['status'] as String,
        method: json['method'] as String?,
        paidAt: _tn(json['paid_at']),
        qrExpiresAt: _tn(json['qr_expires_at']),
      );
}

/// GET /products/:pid/billing
class Billing {
  const Billing({
    required this.order,
    required this.payments,
    required this.productStatus,
    required this.price,
    this.subscriptionFee = 0,
  });

  final OrderInfo? order;
  final List<PaymentItem> payments;
  final String productStatus;
  final int price;

  /// Biaya langganan per bulan, ditagih sendiri setelah produk lunas.
  final int subscriptionFee;

  /// Harga produk yang sudah terbayar (tanpa langganan).
  int get paidTotal => payments.where((p) => p.isPaid).fold(0, (a, p) => a + p.base);

  factory Billing.fromJson(Map<String, dynamic> json) => Billing(
        order: json['order'] == null
            ? null
            : OrderInfo.fromJson(json['order'] as Map<String, dynamic>),
        payments: ((json['payments'] as List?) ?? const [])
            .map((e) => PaymentItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        productStatus: json['product_status'] as String,
        price: (json['price'] as num).toInt(),
        subscriptionFee: (json['subscription_fee'] as num?)?.toInt() ?? 0,
      );
}

/// QRIS untuk satu tagihan (POST /payments/:id/pay). QR yang masih berlaku dipakai
/// ulang oleh server, jadi respons yang sama muncul lagi setelah aplikasi dibuka kembali.
class QrisPayment {
  const QrisPayment({
    required this.qrString,
    required this.amount,
    required this.expiresAt,
    required this.secondsLeft,
    this.qrUrl,
    this.pollSeconds = 10,
  });

  final String qrString; // teks QR; gambar dibuat di aplikasi

  /// Link gambar QR dari penyedia; inilah yang disalin tombol "Salin kode QR".
  final String? qrUrl;

  /// Jarak cek status otomatis (detik), ditentukan server.
  final int pollSeconds;
  final int amount;
  final DateTime expiresAt;

  /// Sisa waktu menurut server. Hitung mundur memakai ini, bukan jam HP.
  final int secondsLeft;

  factory QrisPayment.fromJson(Map<String, dynamic> json) => QrisPayment(
        qrString: json['qr_string'] as String,
        amount: (json['amount'] as num).toInt(),
        expiresAt: _t(json['expires_at']),
        secondsLeft: (json['seconds_left'] as num).toInt(),
        qrUrl: json['qr_url'] as String?,
        pollSeconds: ((json['poll_seconds'] as num?) ?? 10).toInt(),
      );
}

// ------------------------------- admin -------------------------------

class AdminProduct {
  const AdminProduct({
    required this.id,
    required this.serial,
    required this.status,
    required this.paidCount,
    required this.paymentCount,
    required this.createdAt,
    this.claimedAt,
    this.ownerId,
    this.ownerUsername,
    this.ownerEmail,
  });

  final int id;
  final String serial;
  final String status;
  final DateTime createdAt;
  final DateTime? claimedAt;
  final int? ownerId;
  final String? ownerUsername;
  final String? ownerEmail;
  final int paidCount;
  final int paymentCount;

  factory AdminProduct.fromJson(Map<String, dynamic> json) => AdminProduct(
        id: (json['id'] as num).toInt(),
        serial: json['serial'] as String,
        status: json['status'] as String,
        createdAt: _t(json['created_at']),
        claimedAt: _tn(json['claimed_at']),
        ownerId: (json['owner_id'] as num?)?.toInt(),
        ownerUsername: json['owner_username'] as String?,
        ownerEmail: json['owner_email'] as String?,
        paidCount: ((json['paid_count'] as num?) ?? 0).toInt(),
        paymentCount: ((json['payment_count'] as num?) ?? 0).toInt(),
      );
}

class AdminProductDetail {
  const AdminProductDetail({
    required this.product,
    this.order,
    required this.payments,
  });

  final AdminProduct product;
  final OrderInfo? order;
  final List<PaymentItem> payments;

  factory AdminProductDetail.fromJson(Map<String, dynamic> json) => AdminProductDetail(
        product: AdminProduct.fromJson(json),
        order: json['order'] == null
            ? null
            : OrderInfo.fromJson(json['order'] as Map<String, dynamic>),
        payments: ((json['payments'] as List?) ?? const [])
            .map((e) => PaymentItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Produk baru dari admin: serial + kode klaim (kode hanya tampil sekali).
class CreatedProduct {
  const CreatedProduct({required this.serial, required this.claimCode});

  final String serial;
  final String claimCode;

  factory CreatedProduct.fromJson(Map<String, dynamic> json) => CreatedProduct(
        serial: (json['product'] as Map<String, dynamic>)['serial'] as String,
        claimCode: json['claim_code'] as String,
      );
}
