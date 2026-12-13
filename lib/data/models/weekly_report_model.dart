import '../../core/constants/sensor_meta.dart';

/// Per-day electricity, water, and alert totals inside a Saturday–Friday week.
class DailyReportEntry {
  const DailyReportEntry({
    required this.date,
    required this.dayNameAr,
    required this.aeratorHours,
    required this.waterM3,
    required this.waterFromSensor,
    required this.alertsCount,
  });

  final DateTime date;
  final String dayNameAr;
  final double aeratorHours;
  final double waterM3;
  final bool waterFromSensor;
  final int alertsCount;

  double electricityKwh(double powerKw) => aeratorHours * powerKw;
}

/// Percentage breakdown of readings in a week for one metric.
class MetricDistribution {
  const MetricDistribution({
    required this.labelAr,
    required this.unit,
    required this.average,
    required this.decimals,
    required this.normalPct,
    required this.highPct,
    required this.lowPct,
    this.sensorType,
  });

  final String labelAr;
  final String unit;
  final double average;
  final int decimals;
  final double normalPct;
  final double highPct;
  final double lowPct;
  final SensorType? sensorType;

  String get formattedAverage => average.toStringAsFixed(decimals);
}

/// Complete Saturday-to-Friday weekly report payload.
class WeeklyReportData {
  const WeeklyReportData({
    required this.weekOffset,
    required this.weekStart,
    required this.weekEnd,
    required this.aeratorPowerKw,
    required this.days,
    required this.distributions,
    required this.hasWaterSensor,
  });

  /// 0 = current week (Sat..Fri), 1 = last week, etc.
  final int weekOffset;
  final DateTime weekStart;
  final DateTime weekEnd;
  final double aeratorPowerKw;
  final List<DailyReportEntry> days;
  final List<MetricDistribution> distributions;
  final bool hasWaterSensor;

  double get totalAeratorHours =>
      days.fold(0.0, (sum, d) => sum + d.aeratorHours);

  double get totalElectricityKwh => totalAeratorHours * aeratorPowerKw;

  double get totalWaterM3 => days.fold(0.0, (sum, d) => sum + d.waterM3);

  int get totalAlerts => days.fold(0, (sum, d) => sum + d.alertsCount);

  static String dayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns Saturday 00:00 for the week containing [reference] minus [weekOffset] weeks.
  static DateTime saturdayFor(DateTime reference, {int weekOffset = 0}) {
    final dayOnly = DateTime(reference.year, reference.month, reference.day);
    // Dart weekday: Mon=1 .. Fri=5, Sat=6, Sun=7.
    final daysSinceSaturday = (dayOnly.weekday + 1) % 7;
    return dayOnly.subtract(Duration(days: daysSinceSaturday + weekOffset * 7));
  }

  static const List<String> weekDayNamesAr = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];
}
