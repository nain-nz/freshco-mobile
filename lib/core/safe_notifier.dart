import 'package:flutter/foundation.dart';

/// Mencegah error "notifyListeners() setelah dispose" saat request async
/// selesai setelah halaman ditutup. Pakai: `class XViewModel extends ChangeNotifier with SafeNotifier`.
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  bool get disposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}
