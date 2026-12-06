import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/data/services/local_storage_service.dart';

/// Kontrol box (lewat backend) + konfigurasi lokal HP.
class SettingRepository {
  SettingRepository({
    required ApiService api,
    required LocalStorageService storage,
  })  : _api = api,
        _storage = storage;

  final ApiService _api;
  final LocalStorageService _storage;

  // ---- di backend ----
  Future<AppSettings> getSettings() => _api.getSettings();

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
  }) =>
      _api.updateSettings(
        tempThresholdC: tempThresholdC,
        gasThreshold: gasThreshold,
        weightToleranceG: weightToleranceG,
        alertTempEnabled: alertTempEnabled,
        alertGasEnabled: alertGasEnabled,
        alertWeightDownEnabled: alertWeightDownEnabled,
        alertWeightUpEnabled: alertWeightUpEnabled,
        peltierEnabled: peltierEnabled,
        fanEnabled: fanEnabled,
      );

  // ---- lokal HP ----
  Future<LocalConfig> loadLocalConfig() => _storage.loadConfig();

  Future<void> saveLocalConfig(LocalConfig config) =>
      _storage.saveConfig(config);
}
