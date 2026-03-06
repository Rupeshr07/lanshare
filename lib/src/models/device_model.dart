class DeviceModel {
  final String id;
  final String name;
  final String ip;
  final int port;
  final bool isSelf;
  final DateTime lastSeen;

  DeviceModel({
    required this.id,
    required this.name,
    required this.ip,
    required this.port,
    this.isSelf = false,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['id'] as String,
      name: json['name'] as String,
      ip: json['ip'] as String,
      port: json['port'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ip': ip,
      'port': port,
    };
  }
}
