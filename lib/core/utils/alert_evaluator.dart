import '../config/app_config.dart';
import '../constants/sensor_meta.dart';
import '../../data/models/aerator_state.dart';
import '../../data/models/alert_model.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/thresholds_model.dart';

class AlertEvaluationResult {
  const AlertEvaluationResult({
    required this.newAlerts,
    required this.shouldPlayDangerSound,
  });

  final List<AlertItem> newAlerts;
  final bool shouldPlayDangerSound;
}

/// Evaluates incoming sensor and AI readings against thresholds with a 15-minute cooldown.
class AlertEvaluator {
  final Map<String, DateTime> _lastTriggeredAt = {};
  bool _hadAbnormalState = true; // Initial mock state has TDS=420 and do30=4.8.

  AlertEvaluationResult evaluate({
    required SensorReading live,
    required AiPrediction ai,
    required Thresholds thresholds,
    required AeratorState aerator,
    required bool soundEnabled,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final created = <AlertItem>[];
    var playDangerSound = false;
    var anyAbnormal = false;

    void tryEmit({
      required String dedupKey,
      required AlertCategory type,
      required AlertSeverity severity,
      required String sensor,
      required double value,
      required String title,
      required String message,
    }) {
      final prev = _lastTriggeredAt[dedupKey];
      if (prev != null && ts.difference(prev) < AppConfig.alertCooldown) {
        return;
      }
      _lastTriggeredAt[dedupKey] = ts;
      created.add(
        AlertItem(
          id: '${dedupKey}_${ts.millisecondsSinceEpoch}',
          ts: ts,
          type: type,
          severity: severity,
          sensor: sensor,
          value: value,
          title: title,
          message: message,
          read: false,
        ),
      );
    }

    // Check each physical sensor against thresholds
    final sensorValues = <(SensorMetadata, double)>[
      (SensorCatalog.temp, live.temp),
      (SensorCatalog.ph, live.ph),
      (SensorCatalog.tds, live.tds),
      (SensorCatalog.turb, live.turb),
    ];

    for (final (meta, value) in sensorValues) {
      final status = thresholds.evaluateSensor(meta.type, value);
      if (status != ReadingStatus.ok) {
        anyAbnormal = true;
        final direction = status == ReadingStatus.high ? 'أعلى' : 'أقل';
        final rangeText = thresholds.normalRangeDashboardAr(meta.type);
        final unitPart = meta.unit.isEmpty ? '' : ' ${meta.unit}';
        tryEmit(
          dedupKey: 'sensor_${meta.id}_${status.name}',
          type: AlertCategory.sensor,
          severity: AlertSeverity.warn,
          sensor: meta.id,
          value: value,
          title: '${meta.nameAr} $direction من الطبيعي',
          message: '${meta.formatValue(value)}$unitPart · $rangeText',
        );
      }
    }

    // Check forecast DO vs aerator start threshold
    if (ai.do30Min < aerator.startBelow) {
      anyAbnormal = true;
      final autoSuffix =
          aerator.isAuto ? ' · تم تشغيل البدال تلقائياً' : '';
      tryEmit(
        dedupKey: 'do_forecast_low',
        type: AlertCategory.doAlert,
        severity: AlertSeverity.danger,
        sensor: 'do_30min',
        value: ai.do30Min,
        title: 'الأكسجين هيقل خلال 30 دقيقة',
        message: 'التوقع ${ai.do30Min.toStringAsFixed(1)} mg/L$autoSuffix',
      );
    }

    // Check immediate DO danger threshold
    if (ai.doNow < thresholds.doDanger) {
      anyAbnormal = true;
      final prev = _lastTriggeredAt['do_now_danger'];
      final cooledDown =
          prev == null || ts.difference(prev) >= AppConfig.alertCooldown;
      if (cooledDown && soundEnabled) {
        playDangerSound = true;
      }
      tryEmit(
        dedupKey: 'do_now_danger',
        type: AlertCategory.doAlert,
        severity: AlertSeverity.danger,
        sensor: 'do_now',
        value: ai.doNow,
        title: 'الأكسجين في مستوى الخطر',
        message:
            'القيمة الحالية ${ai.doNow.toStringAsFixed(1)} mg/L أقل من ${thresholds.doDanger.toStringAsFixed(1)}',
      );
    }

    // Recovery alert when everything returns to normal
    if (!anyAbnormal && _hadAbnormalState) {
      tryEmit(
        dedupKey: 'all_ok',
        type: AlertCategory.sensor,
        severity: AlertSeverity.ok,
        sensor: 'all',
        value: ai.doNow,
        title: 'كل القراءات رجعت طبيعية',
        message: aerator.isAuto && !aerator.state
            ? 'تم إيقاف البدال'
            : 'جودة المياه مستقرة الآن',
      );
    }

    _hadAbnormalState = anyAbnormal;

    return AlertEvaluationResult(
      newAlerts: created,
      shouldPlayDangerSound: playDangerSound,
    );
  }
}
