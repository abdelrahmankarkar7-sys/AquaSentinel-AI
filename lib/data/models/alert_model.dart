enum AlertCategory {
  doAlert('do'),
  sensor('sensor');

  const AlertCategory(this.wireValue);
  final String wireValue;

  static AlertCategory fromString(String? raw) =>
      raw == 'do' ? AlertCategory.doAlert : AlertCategory.sensor;
}

enum AlertSeverity {
  danger,
  warn,
  ok;

  static AlertSeverity fromString(String? raw) => switch (raw) {
        'danger' => AlertSeverity.danger,
        'warn' => AlertSeverity.warn,
        _ => AlertSeverity.ok,
      };
}

class AlertItem {
  const AlertItem({
    required this.id,
    required this.ts,
    required this.type,
    required this.severity,
    required this.sensor,
    required this.value,
    required this.title,
    required this.message,
    required this.read,
  });

  final String id;
  final DateTime ts;
  final AlertCategory type;
  final AlertSeverity severity;
  final String sensor;
  final double value;
  final String title;
  final String message;
  final bool read;

  AlertItem copyWith({bool? read}) {
    return AlertItem(
      id: id,
      ts: ts,
      type: type,
      severity: severity,
      sensor: sensor,
      value: value,
      title: title,
      message: message,
      read: read ?? this.read,
    );
  }

  factory AlertItem.fromMap(String id, Map<dynamic, dynamic> map) {
    final tsSec = (map['ts'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return AlertItem(
      id: id,
      ts: DateTime.fromMillisecondsSinceEpoch(tsSec * 1000),
      type: AlertCategory.fromString(map['type'] as String?),
      severity: AlertSeverity.fromString(map['severity'] as String?),
      sensor: (map['sensor'] as String?) ?? '',
      value: (map['value'] as num?)?.toDouble() ?? 0.0,
      title: (map['title'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      read: (map['read'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'ts': ts.millisecondsSinceEpoch ~/ 1000,
        'type': type.wireValue,
        'severity': severity.name,
        'sensor': sensor,
        'value': value,
        'title': title,
        'message': message,
        'read': read,
      };
}

class NotificationSettings {
  const NotificationSettings({
    this.pushEnabled = true,
    this.oxygenSoundEnabled = true,
  });

  final bool pushEnabled;
  final bool oxygenSoundEnabled;

  NotificationSettings copyWith({
    bool? pushEnabled,
    bool? oxygenSoundEnabled,
  }) {
    return NotificationSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      oxygenSoundEnabled: oxygenSoundEnabled ?? this.oxygenSoundEnabled,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.farmName,
    required this.email,
    this.pondIds = const ['pond_1'],
  });

  final String uid;
  final String name;
  final String farmName;
  final String email;
  final List<String> pondIds;
}
