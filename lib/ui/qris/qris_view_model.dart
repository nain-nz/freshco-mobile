import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Halaman QRIS satu tagihan: meminta QR dari server (QR yang masih berlaku dipakai
/// ulang), menghitung mundur sampai kedaluwarsa, dan mengecek status otomatis.
class QrisViewModel extends ChangeNotifier with SafeNotifier {
  QrisViewModel({required this.productRepository, required this.item}) {
    start();
  }

  final ProductRepository productRepository;
  final PaymentItem item;

  QrisPayment? qris;
  bool loading = true;
  bool checking = false; // hanya untuk tombol "Cek status" (spinner), bukan polling otomatis
  bool _inFlight = false; // ada request cek status yang sedang berjalan (otomatis atau manual)
  bool paid = false;
  String? error;

  DateTime? _deadline;
  Duration remaining = Duration.zero;
  Timer? _tick;
  Timer? _poll;

  /// QR sudah lewat waktunya dan belum dibayar.
  bool get expired => qris != null && !paid && remaining <= Duration.zero;

  bool get showQr => qris != null && !paid && !expired;

  /// Meminta QR. Dipakai saat halaman dibuka dan saat tombol "Buat QR baru" ditekan.
  Future<void> start() async {
    _stopTimers();
    loading = true;
    error = null;
    notifyListeners();
    try {
      final q = await productRepository.payInvoice(item.id);
      qris = q;
      // Sisa waktu dari server, supaya sama persis walau jam HP tidak tepat.
      _deadline = DateTime.now().add(Duration(seconds: q.secondsLeft));
      _updateRemaining();
      loading = false;
      notifyListeners();
      _startTimers();
      // Mungkin sudah dibayar sebelum aplikasi dibuka lagi.
      unawaited(checkStatus(silent: true));
      return;
    } on ApiException catch (e) {
      error = e.message;
    } catch (e) {
      // Saat debug tampilkan penyebabnya (mis. respons server tidak sesuai).
      error = kDebugMode ? 'Gagal membuat QRIS: $e' : 'Gagal membuat QRIS';
    }
    loading = false;
    notifyListeners();
  }

  void _updateRemaining() {
    final d = _deadline;
    if (d == null) return;
    final left = d.difference(DateTime.now());
    remaining = left.isNegative ? Duration.zero : left;
  }

  void _startTimers() {
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
      if (remaining <= Duration.zero) {
        _stopTimers();
        // Beri kesempatan terakhir: mungkin dibayar tepat sebelum habis.
        unawaited(checkStatus(silent: true));
      }
      notifyListeners();
    });
    final every = Duration(seconds: (qris?.pollSeconds ?? 10).clamp(2, 60));
    _poll = Timer.periodic(every, (_) => checkStatus(silent: true));
  }

  void _stopTimers() {
    _tick?.cancel();
    _poll?.cancel();
    _tick = null;
    _poll = null;
  }

  /// Menanyakan status ke server. [silent] = tidak menampilkan error (polling otomatis).
  /// Mengembalikan pesan untuk tombol "Cek status" (null kalau silent).
  Future<String?> checkStatus({bool silent = false}) async {
    if (_inFlight || paid) return null;
    _inFlight = true;
    if (!silent) {
      checking = true;
      notifyListeners();
    }
    String? message;
    try {
      final status = await productRepository.checkPayment(item.id);
      if (status == 'paid') {
        paid = true;
        _stopTimers();
      } else if (!silent) {
        message = 'Belum ada pembayaran masuk';
      }
    } on ApiException catch (e) {
      if (!silent) message = e.message;
    } catch (_) {
      if (!silent) message = 'Gagal mengecek status';
    }
    _inFlight = false;
    checking = false;
    notifyListeners();
    return message;
  }

  /// Menyalin link QR. Kalau link tidak ada (QR lama), jatuh ke teks QR.
  Future<void> copyQr() async {
    final q = qris;
    if (q == null) return;
    final link = q.qrUrl;
    await Clipboard.setData(ClipboardData(text: (link != null && link.isNotEmpty) ? link : q.qrString));
  }

  /// "14:59" atau, kalau lebih dari satu jam, "23:59:59".
  String get remainingLabel {
    final s = remaining.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }
}
