import 'package:dashboard/core/constants.dart';

/// Kelompok alert untuk filter dan warna: gas, suhu, berat.
enum AlertGroup { gas, suhu, berat, lain }

class Alert {
  const Alert({
    required this.id,
    required this.time,
    required this.channel,
    required this.type,
    required this.value,
    required this.acknowledged,
  });

  final int id;
  final DateTime time;
  final String channel;
  final String type;
  final double? value;
  final bool acknowledged;

  /// Kelompok alert (dari tipe; kalau tipe tidak dikenal, dari nama channel).
  AlertGroup get group {
    switch (type) {
      case AlertTypes.gasTinggi:
        return AlertGroup.gas;
      case AlertTypes.suhuTinggi:
        return AlertGroup.suhu;
      case AlertTypes.beratRendah:
      case AlertTypes.beratBerkurang:
      case AlertTypes.beratBertambah:
        return AlertGroup.berat;
    }
    if (channel == ChannelNames.gas) return AlertGroup.gas;
    if (channel == ChannelNames.berat) return AlertGroup.berat;
    if (ChannelNames.temps.contains(channel)) return AlertGroup.suhu;
    return AlertGroup.lain;
  }

  /// Teks yang ditampilkan di daftar alert.
  String get label {
    switch (type) {
      case AlertTypes.gasTinggi:
        return 'Gas melewati ambang';
      case AlertTypes.suhuTinggi:
        return 'Suhu terlalu tinggi';
      case AlertTypes.beratRendah:
        return 'Berat makanan rendah';
      case AlertTypes.beratBerkurang:
        return 'Berat berkurang, ada yang mengambil?';
      case AlertTypes.beratBertambah:
        return 'Berat bertambah';
      default:
        return type;
    }
  }

  factory Alert.fromJson(Map<String, dynamic> json) => Alert(
        id: (json['id'] as num).toInt(),
        time: DateTime.parse(json['time'] as String).toLocal(),
        channel: (json['channel'] as String?) ?? '',
        type: json['type'] as String,
        value: (json['value'] as num?)?.toDouble(),
        acknowledged: json['acknowledged'] as bool,
      );

  Alert copyWith({bool? acknowledged}) => Alert(
        id: id,
        time: time,
        channel: channel,
        type: type,
        value: value,
        acknowledged: acknowledged ?? this.acknowledged,
      );
}
