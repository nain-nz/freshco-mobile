import 'package:dashboard/data/models/alert.dart';
import 'package:dashboard/data/services/api_service.dart';

class AlertRepository {
  AlertRepository({required ApiService api}) : _api = api;

  final ApiService _api;

  Future<List<Alert>> list({bool unreadOnly = false, int limit = 50}) =>
      _api.alerts(unreadOnly: unreadOnly, limit: limit);

  /// Untuk badge di ikon lonceng.
  Future<int> unreadCount() => _api.unreadCount();

  Future<void> acknowledge(int id) => _api.ackAlert(id);

  Future<void> acknowledgeAll() => _api.ackAllAlerts();

  Future<int> deleteMany(List<int> ids) => _api.deleteAlerts(ids);
}
