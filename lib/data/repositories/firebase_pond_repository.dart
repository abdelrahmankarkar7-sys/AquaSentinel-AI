import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/weekly_report_builder.dart';
import '../models/aerator_state.dart';
import '../models/alert_model.dart';
import '../models/pond_reading.dart';
import '../models/pond_state.dart';
import '../models/thresholds_model.dart';
import '../models/weekly_report_model.dart';
import 'pond_repository.dart';

/// Live Firebase Realtime Database repository matching the `/ponds/{pondId}` contract.
class FirebasePondRepository implements PondRepository {
  FirebasePondRepository({FirebaseDatabase? database})
      : _db = database ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: AppConfig.firebaseDatabaseUrl,
            );

  final FirebaseDatabase _db;

  DatabaseReference _pondRef(String pondId) => _db.ref('ponds/$pondId');

  @override
  Stream<PondState> watchPond(String pondId) {
    return _pondRef(pondId).onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return _emptyFallback(pondId);
      }

      final map = raw;
      final name = (map['name'] as String?) ?? 'حوض رقم 1';

      final deviceMap = map['device'] as Map<dynamic, dynamic>? ?? const {};
      final liveMap = map['live'] as Map<dynamic, dynamic>? ?? const {};
      final aiMap = map['ai'] as Map<dynamic, dynamic>? ?? const {};
      final aeratorMap = map['aerator'] as Map<dynamic, dynamic>? ?? const {};
      final thresholdsMap =
          map['thresholds'] as Map<dynamic, dynamic>? ?? const {};

      final rawHistory = map['history'] as Map<dynamic, dynamic>? ?? const {};
      final history = rawHistory.values
          .whereType<Map>()
          .map(SensorReading.fromMap)
          .toList()
        ..sort((a, b) => b.ts.compareTo(a.ts));

      final rawAlerts = map['alerts'] as Map<dynamic, dynamic>? ?? const {};
      final alerts = rawAlerts.entries
          .where((e) => e.value is Map)
          .map(
            (e) => AlertItem.fromMap(
              e.key.toString(),
              e.value as Map<dynamic, dynamic>,
            ),
          )
          .toList()
        ..sort((a, b) => b.ts.compareTo(a.ts));

      final rawWater =
          map['water_daily'] as Map<dynamic, dynamic>? ?? const {};
      final manualWaterByDay = <String, double>{};
      for (final entry in rawWater.entries) {
        final v = (entry.value as num?)?.toDouble();
        if (v != null) {
          manualWaterByDay[entry.key.toString()] = v;
        }
      }

      final aeratorPowerKw =
          (aeratorMap['power_kw'] as num?)?.toDouble() ?? 0.75;

      return PondState(
        pondId: pondId,
        name: name,
        device: DeviceInfo.fromMap(deviceMap),
        live: SensorReading.fromMap(liveMap),
        ai: AiPrediction.fromMap(aiMap),
        history: history,
        aerator: AeratorState.fromMap(aeratorMap),
        thresholds: Thresholds.fromMap(thresholdsMap),
        alerts: alerts,
        aeratorPowerKw: aeratorPowerKw,
        manualWaterByDay: manualWaterByDay,
      );
    });
  }

  PondState _emptyFallback(String pondId) {
    final now = DateTime.now();
    return PondState(
      pondId: pondId,
      name: 'حوض رقم 1',
      device: DeviceInfo(id: 'ESP32-01', online: false, lastSeen: now),
      live: SensorReading(ts: now, temp: 0, ph: 0, tds: 0, turb: 0),
      ai: AiPrediction(
        doNow: 0,
        do30Min: 0,
        waterQuality: WaterQualityLevel.medium,
        ts: now,
      ),
      history: const [],
      aerator: const AeratorState(
        mode: AeratorMode.auto,
        manualOn: false,
        state: false,
        startBelow: 4.5,
        stopAt: 5.5,
        log: [],
        todayRunDuration: Duration.zero,
      ),
      thresholds: const Thresholds(),
      alerts: const [],
    );
  }

  @override
  Future<void> setAeratorMode(String pondId, AeratorMode mode) {
    return _pondRef(pondId).child('aerator/mode').set(mode.wireValue);
  }

  @override
  Future<void> setManualAeratorPower(String pondId, bool on) {
    return _pondRef(pondId).child('aerator/manual_on').set(on);
  }

  @override
  Future<void> updateAeratorThresholds(
    String pondId, {
    required double startBelow,
    required double stopAt,
  }) {
    return _pondRef(pondId).child('aerator').update({
      'start_below': startBelow,
      'stop_at': stopAt,
    });
  }

  @override
  Future<void> updateThresholds(String pondId, Thresholds thresholds) {
    return _pondRef(pondId).child('thresholds').set(thresholds.toMap());
  }

  @override
  Future<void> updateAeratorPowerKw(String pondId, double powerKw) {
    return _pondRef(pondId).child('aerator/power_kw').set(powerKw);
  }

  @override
  Future<void> setManualWaterUsage(
    String pondId,
    DateTime day,
    double cubicMeters,
  ) {
    return _pondRef(pondId)
        .child('water_daily/${WeeklyReportData.dayKey(day)}')
        .set(cubicMeters);
  }

  @override
  WeeklyReportData buildWeeklyReport(PondState pond, {int weekOffset = 0}) {
    return WeeklyReportBuilder.build(
      pond,
      weekOffset: weekOffset,
      allowMockFallback: false,
    );
  }

  @override
  Future<void> markAllAlertsRead(String pondId) async {
    final snap = await _pondRef(pondId).child('alerts').get();
    if (!snap.exists || snap.value is! Map) return;
    final updates = <String, dynamic>{};
    for (final entry in (snap.value as Map).entries) {
      updates['${entry.key}/read'] = true;
    }
    if (updates.isNotEmpty) {
      await _pondRef(pondId).child('alerts').update(updates);
    }
  }

  @override
  Future<void> pairDevice(String pondId, String deviceId) {
    return _pondRef(pondId).child('device/id').set(deviceId);
  }

  @override
  Future<void> setDeviceOnline(String pondId, bool online) async {}

  @override
  void dispose() {}
}
