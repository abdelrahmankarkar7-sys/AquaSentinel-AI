import 'dart:math' as math;

import '../../data/models/aerator_state.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/thresholds_model.dart';
import '../../data/models/weekly_report_model.dart';
import '../constants/sensor_meta.dart';

/// Builds a Saturday–Friday [WeeklyReportData] from [PondState].
class WeeklyReportBuilder {
  WeeklyReportBuilder._();

  static WeeklyReportData build(
    PondState pond, {
    int weekOffset = 0,
    bool allowMockFallback = false,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = WeeklyReportData.saturdayFor(now, weekOffset: weekOffset);
    final weekEnd = weekStart.add(const Duration(days: 6));

    final days = <DailyReportEntry>[];
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final dayEnd = day.add(const Duration(days: 1));
      final key = WeeklyReportData.dayKey(day);
      final dayName = WeeklyReportData.weekDayNamesAr[i];

      final isFuture = day.isAfter(today);
      final isToday = day == today;

      // 1. Aerator hours for this day
      double aeratorHours;
      if (isFuture) {
        aeratorHours = 0.0;
      } else if (isToday) {
        aeratorHours = double.parse(
          (pond.aerator.todayRunDuration.inSeconds / 3600.0).toStringAsFixed(2),
        );
      } else {
        final fromLog = _computeHoursFromLog(pond.aerator.log, day, dayEnd);
        if (fromLog > 0 || !allowMockFallback) {
          aeratorHours = double.parse(fromLog.toStringAsFixed(2));
        } else {
          aeratorHours = _mockAeratorHours(day, weekOffset, i);
        }
      }

      // 2. Water consumption in m³ (manual entry, or 0 if not entered / no sensor)
      final manualWater = pond.manualWaterByDay[key];
      final waterM3 = isFuture ? 0.0 : (manualWater ?? 0.0);

      // 3. Alerts count for this day
      final realAlerts = pond.alerts
          .where((a) => !a.ts.isBefore(day) && a.ts.isBefore(dayEnd))
          .length;
      final alertsCount = isFuture
          ? 0
          : (realAlerts > 0 || !allowMockFallback
              ? realAlerts
              : _mockAlertsCount(day, weekOffset, i));

      days.add(
        DailyReportEntry(
          date: day,
          dayNameAr: dayName,
          aeratorHours: aeratorHours,
          waterM3: waterM3,
          waterFromSensor: false,
          alertsCount: alertsCount,
        ),
      );
    }

    // 4. Sensor + DO distributions for this Saturday..Friday window
    final weekReadings = pond.history
        .where(
          (r) =>
              !r.ts.isBefore(weekStart) &&
              r.ts.isBefore(weekEnd.add(const Duration(days: 1))),
        )
        .toList();

    final distributions = weekReadings.length >= 12
        ? _computeDistributions(weekReadings, pond.thresholds)
        : (allowMockFallback
            ? _mockDistributions(weekOffset, pond)
            : _computeDistributions(weekReadings, pond.thresholds));

    return WeeklyReportData(
      weekOffset: weekOffset,
      weekStart: weekStart,
      weekEnd: weekEnd,
      aeratorPowerKw: pond.aeratorPowerKw,
      days: days,
      distributions: distributions,
      hasWaterSensor: false,
    );
  }

  static double _computeHoursFromLog(
    List<AeratorLogEntry> log,
    DateTime dayStart,
    DateTime dayEnd,
  ) {
    final dayEvents = log
        .where((e) => !e.ts.isBefore(dayStart) && e.ts.isBefore(dayEnd))
        .toList()
      ..sort((a, b) => a.ts.compareTo(b.ts));

    var totalSeconds = 0;
    DateTime? activeStart;
    for (final event in dayEvents) {
      if (event.on && activeStart == null) {
        activeStart = event.ts;
      } else if (!event.on && activeStart != null) {
        totalSeconds += event.ts.difference(activeStart).inSeconds;
        activeStart = null;
      }
    }
    if (activeStart != null) {
      totalSeconds += dayEnd.difference(activeStart).inSeconds;
    }
    return totalSeconds / 3600.0;
  }

  static List<MetricDistribution> _computeDistributions(
    List<SensorReading> readings,
    Thresholds thresholds,
  ) {
    if (readings.isEmpty) {
      return [
        for (final meta in SensorCatalog.all)
          MetricDistribution(
            labelAr: meta.shortAr,
            unit: meta.unit,
            average: 0,
            decimals: meta.decimals,
            normalPct: 0,
            highPct: 0,
            lowPct: 0,
            sensorType: meta.type,
          ),
        const MetricDistribution(
          labelAr: 'الأكسجين DO',
          unit: 'mg/L',
          average: 0,
          decimals: 1,
          normalPct: 0,
          highPct: 0,
          lowPct: 0,
        ),
      ];
    }

    MetricDistribution buildSensor(
      SensorMetadata meta,
      double Function(SensorReading r) getter,
    ) {
      var sum = 0.0;
      var okCount = 0;
      var highCount = 0;
      var lowCount = 0;

      for (final r in readings) {
        final v = getter(r);
        sum += v;
        switch (thresholds.evaluateSensor(meta.type, v)) {
          case ReadingStatus.ok:
            okCount++;
          case ReadingStatus.high:
            highCount++;
          case ReadingStatus.low:
            lowCount++;
        }
      }

      final n = readings.length;
      return MetricDistribution(
        labelAr: meta.shortAr,
        unit: meta.unit,
        average: sum / n,
        decimals: meta.decimals,
        normalPct: (okCount / n) * 100,
        highPct: (highCount / n) * 100,
        lowPct: (lowCount / n) * 100,
        sensorType: meta.type,
      );
    }

    // Dissolved oxygen distribution
    var doSum = 0.0;
    var doCount = 0;
    var doNormal = 0;
    var doHigh = 0;
    var doLow = 0;
    for (final r in readings) {
      final v = r.doNow;
      if (v == null) continue;
      doCount++;
      doSum += v;
      if (v < thresholds.doDanger) {
        doLow++;
      } else if (v > 8.5) {
        doHigh++;
      } else {
        doNormal++;
      }
    }

    final doDist = doCount == 0
        ? const MetricDistribution(
            labelAr: 'الأكسجين DO',
            unit: 'mg/L',
            average: 0,
            decimals: 1,
            normalPct: 0,
            highPct: 0,
            lowPct: 0,
          )
        : MetricDistribution(
            labelAr: 'الأكسجين DO',
            unit: 'mg/L',
            average: doSum / doCount,
            decimals: 1,
            normalPct: (doNormal / doCount) * 100,
            highPct: (doHigh / doCount) * 100,
            lowPct: (doLow / doCount) * 100,
          );

    return [
      buildSensor(SensorCatalog.temp, (r) => r.temp),
      buildSensor(SensorCatalog.ph, (r) => r.ph),
      buildSensor(SensorCatalog.tds, (r) => r.tds),
      buildSensor(SensorCatalog.turb, (r) => r.turb),
      doDist,
    ];
  }

  static double _mockAeratorHours(DateTime day, int weekOffset, int dayIdx) {
    final seed = day.day * 3 + dayIdx * 7 + weekOffset * 11;
    final hours = 2.4 + ((seed % 9) * 0.45) + math.sin(seed).abs() * 0.6;
    return double.parse(hours.toStringAsFixed(1));
  }

  static int _mockAlertsCount(DateTime day, int weekOffset, int dayIdx) {
    final seed = day.day + dayIdx * 2 + weekOffset * 3;
    return seed % 3;
  }

  static List<MetricDistribution> _mockDistributions(
    int weekOffset,
    PondState pond,
  ) {
    final shift = (weekOffset % 3) * 2.5;
    return [
      MetricDistribution(
        labelAr: SensorCatalog.temp.shortAr,
        unit: SensorCatalog.temp.unit,
        average: 26.9 + (weekOffset % 2) * 0.4,
        decimals: 1,
        normalPct: 86 - shift,
        highPct: 10 + shift,
        lowPct: 4,
        sensorType: SensorType.temp,
      ),
      MetricDistribution(
        labelAr: SensorCatalog.ph.shortAr,
        unit: SensorCatalog.ph.unit,
        average: 7.5,
        decimals: 1,
        normalPct: 92 - shift,
        highPct: 5 + shift / 2,
        lowPct: 3 + shift / 2,
        sensorType: SensorType.ph,
      ),
      MetricDistribution(
        labelAr: SensorCatalog.tds.shortAr,
        unit: SensorCatalog.tds.unit,
        average: 388 + weekOffset * 6.0,
        decimals: 0,
        normalPct: 74 + shift,
        highPct: 26 - shift,
        lowPct: 0,
        sensorType: SensorType.tds,
      ),
      MetricDistribution(
        labelAr: SensorCatalog.turb.shortAr,
        unit: SensorCatalog.turb.unit,
        average: 19,
        decimals: 0,
        normalPct: 94,
        highPct: 6,
        lowPct: 0,
        sensorType: SensorType.turb,
      ),
      MetricDistribution(
        labelAr: 'الأكسجين DO',
        unit: 'mg/L',
        average: 5.9 - (weekOffset % 2) * 0.2,
        decimals: 1,
        normalPct: 82 - shift,
        highPct: 4,
        lowPct: 14 + shift,
      ),
    ];
  }
}
