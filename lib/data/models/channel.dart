class Channel {
  const Channel({required this.id, required this.deviceId, required this.name});

  final int id;
  final int deviceId;
  final String name;

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
        id: (json['id'] as num).toInt(),
        deviceId: (json['device_id'] as num).toInt(),
        name: json['name'] as String,
      );
}
