/// Physical ESP32 device connectivity metadata.
class DeviceInfo {
  const DeviceInfo({
    required this.id,
    required this.online,
    required this.lastSeen,
  });

  final String id;
  final bool online;
  final DateTime lastSeen;

  DeviceInfo copyWith({
    String? id,
    bool? online,
    DateTime? lastSeen,
  }) {
    return DeviceInfo(
      id: id ?? this.id,
      online: online ?? this.online,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  factory DeviceInfo.fromMap(Map<dynamic, dynamic> map) {
    final lastSeenSec = (map['lastSeen'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return DeviceInfo(
      id: (map['id'] as String?) ?? 'ESP32-01',
      online: (map['online'] as bool?) ?? true,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(lastSeenSec * 1000),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'online': online,
        'lastSeen': lastSeen.millisecondsSinceEpoch ~/ 1000,
      };
}

/// Combined live or historical snapshot of the 4 physical sensors (+ optional DO).
class SensorReading {
  const SensorReading({
    required this.ts,
    required this.temp,
    required this.ph,
    required this.tds,
    required this.turb,
    this.doNow,
  });

  final DateTime ts;
  final double temp;
  final double ph;
  final double tds;
  final double turb;
  final double? doNow;

  SensorReading copyWith({
    DateTime? ts,
    double? temp,
    double? ph,
    double? tds,
    double? turb,
    double? doNow,
  }) {
    return SensorReading(
      ts: ts ?? this.ts,
      temp: temp ?? this.temp,
      ph: ph ?? this.ph,
      tds: tds ?? this.tds,
      turb: turb ?? this.turb,
      doNow: doNow ?? this.doNow,
    );
  }

  factory SensorReading.fromMap(Map<dynamic, dynamic> map) {
    final tsSec = (map['ts'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return SensorReading(
      ts: DateTime.fromMillisecondsSinceEpoch(tsSec * 1000),
      temp: (map['temp'] as num?)?.toDouble() ?? 27.0,
      ph: (map['ph'] as num?)?.toDouble() ?? 7.5,
      tds: (map['tds'] as num?)?.toDouble() ?? 380.0,
      turb: (map['turb'] as num?)?.toDouble() ?? 18.0,
      doNow: (map['do_now'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
        'ts': ts.millisecondsSinceEpoch ~/ 1000,
        'temp': double.parse(temp.toStringAsFixed(1)),
        'ph': double.parse(ph.toStringAsFixed(1)),
        'tds': tds.round(),
        'turb': turb.round(),
        if (doNow != null) 'do_now': double.parse(doNow!.toStringAsFixed(1)),
      };
}

enum WaterQualityLevel {
  good,
  medium,
  bad;

  String get labelAr => switch (this) {
        WaterQualityLevel.good => 'مقبول',
        WaterQualityLevel.medium => 'متوسط',
        WaterQualityLevel.bad => 'خطر',
      };

  static WaterQualityLevel fromString(String? raw) => switch (raw) {
        'good' => WaterQualityLevel.good,
        'bad' => WaterQualityLevel.bad,
        _ => WaterQualityLevel.medium,
      };
}

/// Output from the external ML model (`/ponds/{pondId}/ai`).
class AiPrediction {
  const AiPrediction({
    required this.doNow,
    required this.do30Min,
    required this.waterQuality,
    required this.ts,
  });

  final double doNow;
  final double do30Min;
  final WaterQualityLevel waterQuality;
  final DateTime ts;

  bool get isDropping => do30Min < doNow - 0.1;

  factory AiPrediction.fromMap(Map<dynamic, dynamic> map) {
    final tsSec = (map['ts'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    return AiPrediction(
      doNow: (map['do_now'] as num?)?.toDouble() ?? 6.2,
      do30Min: (map['do_30min'] as num?)?.toDouble() ?? 4.8,
      waterQuality: WaterQualityLevel.fromString(map['water_quality'] as String?),
      ts: DateTime.fromMillisecondsSinceEpoch(tsSec * 1000),
    );
  }
}
