import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/alert.dart';
import 'package:dashboard/data/repositories/alert_repository.dart';
import 'package:dashboard/data/services/api_service.dart';

/// Kelompok yang bisa dipilih di filter (kelompok `lain` selalu tampil).
const List<AlertGroup> kFilterGroups = <AlertGroup>[
  AlertGroup.gas,
  AlertGroup.suhu,
  AlertGroup.berat,
];

class AlertsViewModel extends ChangeNotifier with SafeNotifier {
  AlertsViewModel({required this.alertRepository}) {
    load();
  }

  final AlertRepository alertRepository;

  List<Alert> alerts = <Alert>[];
  bool loading = true;
  String? error;

  // ---------------------------------------------------------------- filter

  /// Kelompok yang ditampilkan. Semua terpilih = tanpa filter.
  Set<AlertGroup> groups = <AlertGroup>{...kFilterGroups};
  bool onlyUnread = false;

  bool get filterActive => groups.length != kFilterGroups.length || onlyUnread;

  /// Alert yang lolos filter (urutan tetap: terbaru di atas).
  List<Alert> get visible => alerts.where((a) {
        if (onlyUnread && a.acknowledged) return false;
        return a.group == AlertGroup.lain || groups.contains(a.group);
      }).toList();

  /// Jumlah alert per kelompok (dari semua alert, bukan yang sudah tersaring).
  int countOf(AlertGroup g) => alerts.where((a) => a.group == g).length;

  int get unreadCount => alerts.where((a) => !a.acknowledged).length;

  void toggleGroup(AlertGroup g, bool on) {
    final next = <AlertGroup>{...groups};
    on ? next.add(g) : next.remove(g);
    groups = next;
    _dropHiddenSelection();
    notifyListeners();
  }

  void setOnlyUnread(bool v) {
    onlyUnread = v;
    _dropHiddenSelection();
    notifyListeners();
  }

  void resetFilter() {
    groups = <AlertGroup>{...kFilterGroups};
    onlyUnread = false;
    notifyListeners();
  }

  // ------------------------------------------------------------ mode hapus

  bool selecting = false;
  bool deleting = false;

  /// Pesan gagal hapus (ditampilkan sebagai SnackBar, bukan banner daftar).
  String? deleteError;
  Set<int> selected = <int>{};

  bool get allVisibleSelected {
    final v = visible;
    return v.isNotEmpty && v.every((a) => selected.contains(a.id));
  }

  void startSelecting([Alert? first]) {
    selecting = true;
    selected = first == null ? <int>{} : <int>{first.id};
    notifyListeners();
  }

  void cancelSelecting() {
    selecting = false;
    selected = <int>{};
    notifyListeners();
  }

  void toggleSelected(Alert a) {
    final next = <int>{...selected};
    next.contains(a.id) ? next.remove(a.id) : next.add(a.id);
    selected = next;
    notifyListeners();
  }

  void toggleSelectAll() {
    selected = allVisibleSelected
        ? <int>{}
        : <int>{for (final a in visible) a.id};
    notifyListeners();
  }

  void _dropHiddenSelection() {
    if (selected.isEmpty) return;
    final ids = <int>{for (final a in visible) a.id};
    selected = selected.where(ids.contains).toSet();
  }

  /// Menghapus alert terpilih di server, lalu dari daftar. Mengembalikan jumlah
  /// yang dihapus, atau null kalau gagal (pesan ada di [deleteError]).
  Future<int?> deleteSelected() async {
    if (selected.isEmpty || deleting) return null;
    final ids = selected.toList();
    deleting = true;
    deleteError = null;
    notifyListeners();
    try {
      await alertRepository.deleteMany(ids);
      final gone = ids.toSet();
      alerts = alerts.where((a) => !gone.contains(a.id)).toList();
      selecting = false;
      selected = <int>{};
      return ids.length;
    } on ApiException catch (e) {
      deleteError = e.message;
      return null;
    } catch (_) {
      deleteError = 'Gagal menghapus notifikasi';
      return null;
    } finally {
      deleting = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------ data

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      alerts = await alertRepository.list();
      final ids = <int>{for (final a in alerts) a.id};
      selected = selected.where(ids.contains).toSet();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal memuat notifikasi';
    }
    loading = false;
    notifyListeners();
  }

  /// Tandai satu alert sudah dibaca (langsung berubah di layar, lalu kirim ke server).
  Future<void> acknowledge(Alert alert) async {
    if (alert.acknowledged) return;
    _replace(alert.copyWith(acknowledged: true));
    try {
      await alertRepository.acknowledge(alert.id);
    } catch (_) {
      _replace(alert); // gagal: kembalikan
      error = 'Gagal menandai notifikasi';
      notifyListeners();
    }
  }

  Future<void> acknowledgeAll() async {
    final before = alerts;
    alerts = alerts.map((a) => a.copyWith(acknowledged: true)).toList();
    notifyListeners();
    try {
      await alertRepository.acknowledgeAll();
    } catch (_) {
      alerts = before;
      error = 'Gagal menandai semua notifikasi';
      notifyListeners();
    }
  }

  void _replace(Alert updated) {
    alerts = alerts.map((a) => a.id == updated.id ? updated : a).toList();
    notifyListeners();
  }
}
