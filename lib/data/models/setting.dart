/// Pengaturan yang disimpan di backend (tabel settings).
class AppSettings {
  const AppSettings({
    required this.tempThresholdC,
    required this.gasThreshold,
    required this.weightToleranceG,
    required this.alertTempEnabled,
    required this.alertGasEnabled,
    required this.alertWeightDownEnabled,
    required this.alertWeightUpEnabled,
    required this.peltierEnabled,
    required this.fanEnabled,
  });

  /// Alert suhu kalau suhu rata-rata di atas batas ini (C) beberapa menit.
  final double tempThresholdC;

  /// Ambang gas, nilai ADC mentah (ESP32-C3: 0-4095), bukan ppm.
  final double gasThreshold;
  /// Alert berat kalau berat berubah lebih dari ini (g) dalam 1 menit terakhir.
  final double weightToleranceG;

  /// Saklar tiap jenis alert.
  final bool alertTempEnabled;
  final bool alertGasEnabled;
  final bool alertWeightDownEnabled; // berat berkurang
  final bool alertWeightUpEnabled; // berat bertambah

  /// true = Peltier aktif (menyala otomatis oleh box), false = dinonaktifkan.
  final bool peltierEnabled;

  /// false = fan dinonaktifkan (Peltier juga tidak menyala demi keamanan).
  final bool fanEnabled;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        tempThresholdC: ((json['temp_threshold_c'] as num?) ?? 30).toDouble(),
        gasThreshold: ((json['gas_threshold'] as num?) ?? 2600).toDouble(),
        weightToleranceG: ((json['weight_tolerance_g'] as num?) ?? 50).toDouble(),
        alertTempEnabled: (json['alert_temp_enabled'] as bool?) ?? true,
        alertGasEnabled: (json['alert_gas_enabled'] as bool?) ?? true,
        alertWeightDownEnabled: (json['alert_weight_down_enabled'] as bool?) ?? true,
        alertWeightUpEnabled: (json['alert_weight_up_enabled'] as bool?) ?? true,
        peltierEnabled: (json['peltier_enabled'] as bool?) ?? true,
        fanEnabled: (json['fan_enabled'] as bool?) ?? true,
      );

  AppSettings copyWith({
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
      AppSettings(
        tempThresholdC: tempThresholdC ?? this.tempThresholdC,
        gasThreshold: gasThreshold ?? this.gasThreshold,
        weightToleranceG: weightToleranceG ?? this.weightToleranceG,
        alertTempEnabled: alertTempEnabled ?? this.alertTempEnabled,
        alertGasEnabled: alertGasEnabled ?? this.alertGasEnabled,
        alertWeightDownEnabled: alertWeightDownEnabled ?? this.alertWeightDownEnabled,
        alertWeightUpEnabled: alertWeightUpEnabled ?? this.alertWeightUpEnabled,
        peltierEnabled: peltierEnabled ?? this.peltierEnabled,
        fanEnabled: fanEnabled ?? this.fanEnabled,
      );
}

/// Respons PUT /settings. [synced] false = tersimpan, tapi belum sampai ke box.
class UpdateSettingsResult {
  const UpdateSettingsResult({required this.settings, required this.synced});

  final AppSettings settings;
  final bool synced;

  factory UpdateSettingsResult.fromJson(Map<String, dynamic> json) =>
      UpdateSettingsResult(
        settings: AppSettings.fromJson(json['settings'] as Map<String, dynamic>),
        synced: json['synced'] as bool,
      );
}

/// Status Device 2 (cooling) dari MQTT `freshco/cooling/status`.
class CoolingStatus {
  const CoolingStatus({
    required this.peltier,
    required this.fanSpeed,
  });

  final bool peltier;

  /// Kecepatan fan 0-100 (%). 0 = mati.
  final double fanSpeed;

  bool get fan => fanSpeed > 0;

  factory CoolingStatus.fromJson(Map<String, dynamic> json) => CoolingStatus(
        peltier: ((json['peltier'] as num?) ?? 0) != 0,
        fanSpeed: ((json['fan'] as num?) ?? 0).toDouble().clamp(0.0, 100.0),
      );
}

/// Konfigurasi lokal HP (tidak dikirim ke backend).
class LocalConfig {
  const LocalConfig({
    required this.apiBaseUrl,
    required this.mqttHost,
    required this.mqttPort,
  });

  final String apiBaseUrl;
  final String mqttHost;
  final int mqttPort;

  LocalConfig copyWith({String? apiBaseUrl, String? mqttHost, int? mqttPort}) =>
      LocalConfig(
        apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
        mqttHost: mqttHost ?? this.mqttHost,
        mqttPort: mqttPort ?? this.mqttPort,
      );
}
