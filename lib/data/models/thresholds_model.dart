import '../../core/constants/sensor_meta.dart';

enum ReadingStatus {
  ok,
  high,
  low;

  String get labelAr => switch (this) {
        ReadingStatus.ok => 'طبيعي',
        ReadingStatus.high => 'أعلى من الطبيعي',
        ReadingStatus.low => 'أقل من الطبيعي',
      };

  String get shortAr => switch (this) {
        ReadingStatus.ok => 'طبيعي',
        ReadingStatus.high => 'مرتفع',
        ReadingStatus.low => 'منخفض',
      };
}

/// Editable normal ranges and DO danger level (`/ponds/{pondId}/thresholds`).
class Thresholds {
  const Thresholds({
    this.tempMin = 24.0,
    this.tempMax = 30.0,
    this.phMin = 6.5,
    this.phMax = 8.5,
    this.tdsMax = 400.0,
    this.turbMax = 50.0,
    this.doDanger = 4.0,
  });

  final double tempMin;
  final double tempMax;
  final double phMin;
  final double phMax;
  final double tdsMax;
  final double turbMax;
  final double doDanger;

  double minFor(SensorType type) => switch (type) {
        SensorType.temp => tempMin,
        SensorType.ph => phMin,
        SensorType.tds => 0,
        SensorType.turb => 0,
      };

  double maxFor(SensorType type) => switch (type) {
        SensorType.temp => tempMax,
        SensorType.ph => phMax,
        SensorType.tds => tdsMax,
        SensorType.turb => turbMax,
      };

  ReadingStatus evaluateSensor(SensorType type, double value) {
    return switch (type) {
      SensorType.temp => value < tempMin
          ? ReadingStatus.low
          : value > tempMax
              ? ReadingStatus.high
              : ReadingStatus.ok,
      SensorType.ph => value < phMin
          ? ReadingStatus.low
          : value > phMax
              ? ReadingStatus.high
              : ReadingStatus.ok,
      SensorType.tds => value > tdsMax ? ReadingStatus.high : ReadingStatus.ok,
      SensorType.turb =>
        value > turbMax ? ReadingStatus.high : ReadingStatus.ok,
    };
  }

  /// Normalized 0..100 marker position inside a visual range bar.
  double markerPercent(SensorType type, double value) {
    final min = minFor(type);
    final max = maxFor(type);
    final span = (max - min).abs();
    if (span == 0) return 50;
    final paddedMin = min - span * 0.125;
    final paddedMax = max + span * 0.125;
    final pct = ((value - paddedMin) / (paddedMax - paddedMin)) * 100;
    return pct.clamp(4.0, 96.0);
  }

  String normalRangeDashboardAr(SensorType type) {
    return switch (type) {
      SensorType.temp =>
        'الطبيعي ${_fmt(tempMin, 0)} – ${_fmt(tempMax, 0)}',
      SensorType.ph => 'الطبيعي ${_fmt(phMin, 1)} – ${_fmt(phMax, 1)}',
      SensorType.tds => 'الطبيعي أقل من ${_fmt(tdsMax, 0)}',
      SensorType.turb => 'الطبيعي أقل من ${_fmt(turbMax, 0)}',
    };
  }

  String normalRangeSettingLtr(SensorType type) {
    return switch (type) {
      SensorType.temp => '${_fmt(tempMin, 0)} – ${_fmt(tempMax, 0)} °C',
      SensorType.ph => '${_fmt(phMin, 1)} – ${_fmt(phMax, 1)}',
      SensorType.tds => '< ${_fmt(tdsMax, 0)} ppm',
      SensorType.turb => '< ${_fmt(turbMax, 0)} NTU',
    };
  }

  String get doDangerSettingLtr => '< ${doDanger.toStringAsFixed(1)} mg/L';

  String _fmt(double v, int decimals) => v % 1 == 0 && decimals == 0
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(decimals);

  Thresholds copyWith({
    double? tempMin,
    double? tempMax,
    double? phMin,
    double? phMax,
    double? tdsMax,
    double? turbMax,
    double? doDanger,
  }) {
    return Thresholds(
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      phMin: phMin ?? this.phMin,
      phMax: phMax ?? this.phMax,
      tdsMax: tdsMax ?? this.tdsMax,
      turbMax: turbMax ?? this.turbMax,
      doDanger: doDanger ?? this.doDanger,
    );
  }

  factory Thresholds.fromMap(Map<dynamic, dynamic> map) {
    final temp = map['temp'] as Map<dynamic, dynamic>? ?? const {};
    final ph = map['ph'] as Map<dynamic, dynamic>? ?? const {};
    final tds = map['tds'] as Map<dynamic, dynamic>? ?? const {};
    final turb = map['turb'] as Map<dynamic, dynamic>? ?? const {};

    return Thresholds(
      tempMin: (temp['min'] as num?)?.toDouble() ?? 24.0,
      tempMax: (temp['max'] as num?)?.toDouble() ?? 30.0,
      phMin: (ph['min'] as num?)?.toDouble() ?? 6.5,
      phMax: (ph['max'] as num?)?.toDouble() ?? 8.5,
      tdsMax: (tds['max'] as num?)?.toDouble() ?? 400.0,
      turbMax: (turb['max'] as num?)?.toDouble() ?? 50.0,
      doDanger: (map['do_danger'] as num?)?.toDouble() ?? 4.0,
    );
  }

  Map<String, dynamic> toMap() => {
        'temp': {'min': tempMin, 'max': tempMax},
        'ph': {'min': phMin, 'max': phMax},
        'tds': {'max': tdsMax},
        'turb': {'max': turbMax},
        'do_danger': doDanger,
      };
}
