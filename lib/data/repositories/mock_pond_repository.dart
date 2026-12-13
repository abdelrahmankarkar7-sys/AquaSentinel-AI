import 'dart:async';
import 'dart:math' as math;

import '../../core/config/app_config.dart';
import '../../core/utils/alert_evaluator.dart';
import '../../core/utils/weekly_report_builder.dart';
import '../models/aerator_state.dart';
import '../models/alert_model.dart';
import '../models/pond_reading.dart';
import '../models/pond_state.dart';
import '../models/thresholds_model.dart';
import '../models/weekly_report_model.dart';
import 'pond_repository.dart';

/// Realistic slowly-drifting mock repository matching the design HTML values on startup.
class MockPondRepository implements PondRepository {
  MockPondRepository() {
    _state = _buildInitialState();
    _controller.add(_state);
    _timer = Timer.periodic(AppConfig.liveTickInterval, (_) => _tick());
  }

  final _controller = StreamController<PondState>.broadcast();
  final _evaluator = AlertEvaluator();
  final _rng = math.Random(42);
  late PondState _state;
  Timer? _timer;
  int _tickCount = 0;

  @override
  Stream<PondState> watchPond(String pondId) async* {
    yield _state;
    yield* _controller.stream;
  }

  @override
  Future<void> setAeratorMode(String pondId, AeratorMode mode) async {
    final now = DateTime.now();
    var nextState = _state.aerator.state;
    final log = List<AeratorLogEntry>.from(_state.aerator.log);

    if (mode == AeratorMode.auto) {
      if (_state.ai.do30Min < _state.aerator.startBelow) {
        nextState = true;
      } else if (_state.ai.doNow >= _state.aerator.stopAt) {
        nextState = false;
      }
    } else {
      nextState = _state.aerator.manualOn;
    }

    if (nextState != _state.aerator.state) {
      log.insert(
        0,
        AeratorLogEntry(
          id: 'log_${now.millisecondsSinceEpoch}',
          ts: now,
          on: nextState,
          reason: mode,
          doValue: mode == AeratorMode.auto
              ? _state.ai.do30Min
              : _state.ai.doNow,
        ),
      );
    }

    _state = _state.copyWith(
      aerator: _state.aerator.copyWith(
        mode: mode,
        state: nextState,
        log: log,
      ),
    );
    _controller.add(_state);
  }

  @override
  Future<void> setManualAeratorPower(String pondId, bool on) async {
    if (_state.aerator.isAuto) return;
    final now = DateTime.now();
    final log = List<AeratorLogEntry>.from(_state.aerator.log)
      ..insert(
        0,
        AeratorLogEntry(
          id: 'log_${now.millisecondsSinceEpoch}',
          ts: now,
          on: on,
          reason: AeratorMode.manual,
          doValue: _state.ai.doNow,
        ),
      );

    _state = _state.copyWith(
      aerator: _state.aerator.copyWith(
        manualOn: on,
        state: on,
        log: log,
      ),
    );
    _controller.add(_state);
  }

  @override
  Future<void> updateAeratorThresholds(
    String pondId, {
    required double startBelow,
    required double stopAt,
  }) async {
    var nextState = _state.aerator.state;
    if (_state.aerator.isAuto) {
      if (_state.ai.do30Min < startBelow) {
        nextState = true;
      } else if (_state.ai.doNow >= stopAt) {
        nextState = false;
      }
    }
    _state = _state.copyWith(
      aerator: _state.aerator.copyWith(
        startBelow: double.parse(startBelow.toStringAsFixed(1)),
        stopAt: double.parse(stopAt.toStringAsFixed(1)),
        state: nextState,
      ),
    );
    _controller.add(_state);
  }

  @override
  Future<void> updateThresholds(String pondId, Thresholds thresholds) async {
    _state = _state.copyWith(thresholds: thresholds);
    _controller.add(_state);
  }

  @override
  Future<void> updateAeratorPowerKw(String pondId, double powerKw) async {
    _state = _state.copyWith(
      aeratorPowerKw: double.parse(powerKw.toStringAsFixed(2)),
    );
    _controller.add(_state);
  }

  @override
  Future<void> setManualWaterUsage(
    String pondId,
    DateTime day,
    double cubicMeters,
  ) async {
    final updated = Map<String, double>.from(_state.manualWaterByDay);
    updated[WeeklyReportData.dayKey(day)] =
        double.parse(cubicMeters.toStringAsFixed(1));
    _state = _state.copyWith(manualWaterByDay: updated);
    _controller.add(_state);
  }

  @override
  WeeklyReportData buildWeeklyReport(PondState pond, {int weekOffset = 0}) {
    return WeeklyReportBuilder.build(
      pond,
      weekOffset: weekOffset,
      allowMockFallback: true,
    );
  }

  @override
  Future<void> markAllAlertsRead(String pondId) async {
    final updated = _state.alerts
        .map((a) => a.read ? a : a.copyWith(read: true))
        .toList();
    _state = _state.copyWith(alerts: updated);
    _controller.add(_state);
  }

  @override
  Future<void> pairDevice(String pondId, String deviceId) async {
    _state = _state.copyWith(
      device: DeviceInfo(
        id: deviceId.trim().isEmpty ? 'ESP32-01' : deviceId.trim(),
        online: true,
        lastSeen: DateTime.now(),
      ),
    );
    _controller.add(_state);
  }

  @override
  Future<void> setDeviceOnline(String pondId, bool online) async {
    _state = _state.copyWith(
      device: _state.device.copyWith(
        online: online,
        lastSeen: online
            ? DateTime.now()
            : DateTime.now().subtract(const Duration(minutes: 3)),
      ),
    );
    _controller.add(_state);
  }

  void _tick() {
    if (!_state.device.online) return;
    _tickCount++;
    final now = DateTime.now();

    // Gentle realistic oscillation around the reference readings.
    final prev = _state.live;
    final nextTemp =
        (prev.temp + (_rng.nextDouble() - 0.48) * 0.14).clamp(24.5, 30.8);
    final nextPh =
        (prev.ph + (_rng.nextDouble() - 0.5) * 0.05).clamp(6.8, 8.4);
    final nextTds =
        (prev.tds + (_rng.nextDouble() - 0.48) * 3.0).clamp(365.0, 435.0);
    final nextTurb =
        (prev.turb + (_rng.nextDouble() - 0.5) * 1.0).clamp(12.0, 35.0);

    final live = SensorReading(
      ts: now,
      temp: double.parse(nextTemp.toStringAsFixed(1)),
      ph: double.parse(nextPh.toStringAsFixed(1)),
      tds: nextTds.roundToDouble(),
      turb: nextTurb.roundToDouble(),
    );

    // Simulate DO response: aerator slowly raises DO; high temp/TDS lowers forecast.
    final aeratorLift = _state.aerator.state ? 0.04 : -0.05;
    final nextDoNow = (_state.ai.doNow + aeratorLift + (_rng.nextDouble() - 0.5) * 0.04)
        .clamp(3.7, 7.4);
    final forecastDelta = _state.aerator.state ? -0.9 : -1.4;
    final nextDo30 =
        (nextDoNow + forecastDelta + math.sin(_tickCount * 0.25) * 0.18)
            .clamp(3.4, 7.0);

    final quality = nextDoNow >= 5.5 && nextDo30 >= 5.0
        ? WaterQualityLevel.good
        : nextDoNow < _state.thresholds.doDanger
            ? WaterQualityLevel.bad
            : WaterQualityLevel.medium;

    final ai = AiPrediction(
      doNow: double.parse(nextDoNow.toStringAsFixed(1)),
      do30Min: double.parse(nextDo30.toStringAsFixed(1)),
      waterQuality: quality,
      ts: now,
    );

    // Mirror ESP32 auto/manual relay logic.
    var relayOn = _state.aerator.state;
    final log = List<AeratorLogEntry>.from(_state.aerator.log);
    if (_state.aerator.isAuto) {
      if (ai.do30Min < _state.aerator.startBelow && !relayOn) {
        relayOn = true;
        log.insert(
          0,
          AeratorLogEntry(
            id: 'log_${now.millisecondsSinceEpoch}',
            ts: now,
            on: true,
            reason: AeratorMode.auto,
            doValue: ai.do30Min,
          ),
        );
      } else if (ai.doNow >= _state.aerator.stopAt && relayOn) {
        relayOn = false;
        log.insert(
          0,
          AeratorLogEntry(
            id: 'log_${now.millisecondsSinceEpoch}',
            ts: now,
            on: false,
            reason: AeratorMode.auto,
            doValue: ai.doNow,
          ),
        );
      }
    }

    final nextAerator = _state.aerator.copyWith(
      state: relayOn,
      log: log,
      todayRunDuration: relayOn
          ? _state.aerator.todayRunDuration + AppConfig.liveTickInterval
          : _state.aerator.todayRunDuration,
    );

    // Append to history every 6 ticks (30s in demo, represents 5-min cadence).
    final history = List<SensorReading>.from(_state.history);
    if (_tickCount % 6 == 0) {
      history.insert(
        0,
        live.copyWith(doNow: ai.doNow),
      );
      if (history.length > 2016) {
        history.removeLast();
      }
    }

    final eval = _evaluator.evaluate(
      live: live,
      ai: ai,
      thresholds: _state.thresholds,
      aerator: nextAerator,
      soundEnabled: true,
      now: now,
    );

    final alerts = eval.newAlerts.isEmpty
        ? _state.alerts
        : [...eval.newAlerts, ..._state.alerts];

    _state = _state.copyWith(
      device: _state.device.copyWith(lastSeen: now, online: true),
      live: live,
      ai: ai,
      history: history,
      aerator: nextAerator,
      alerts: alerts,
    );
    _controller.add(_state);
  }

  PondState _buildInitialState() {
    final now = DateTime.now();

    // Generate 288 points (24 hours every 5 min) + 7-day history (every hour beyond 24h)
    final history = <SensorReading>[];

    // Most recent 9 rows match design/Readings.html closely
    final seedRows = <(int minsAgo, double temp, double ph, double tds, double turb, double doNow)>[
      (0, 27.4, 7.6, 420, 18, 6.2),
      (5, 27.3, 7.6, 418, 18, 6.0),
      (10, 27.3, 7.5, 412, 17, 5.8),
      (15, 27.1, 7.5, 405, 17, 5.4),
      (20, 27.0, 7.5, 398, 16, 5.0),
      (25, 26.9, 7.4, 394, 16, 4.7),
      (30, 26.8, 7.4, 390, 15, 4.6),
      (35, 26.8, 7.4, 388, 16, 4.9),
      (40, 26.7, 7.3, 385, 15, 5.2),
    ];

    for (final row in seedRows) {
      history.add(
        SensorReading(
          ts: now.subtract(Duration(minutes: row.$1)),
          temp: row.$2,
          ph: row.$3,
          tds: row.$4,
          turb: row.$5,
          doNow: row.$6,
        ),
      );
    }

    // Fill remainder of 24h (up to 288 points, 5 min step)
    for (int i = 9; i < 288; i++) {
      final t = i / 288.0;
      final wave = math.sin(t * math.pi * 2);
      history.add(
        SensorReading(
          ts: now.subtract(Duration(minutes: i * 5)),
          temp: double.parse((26.8 + wave * 1.4).toStringAsFixed(1)),
          ph: double.parse((7.5 + math.cos(t * math.pi * 3) * 0.3).toStringAsFixed(1)),
          tds: (392 - t * 32 + wave * 8).roundToDouble(),
          turb: (18 + math.sin(t * math.pi * 4) * 4).roundToDouble(),
          doNow: double.parse((6.0 + math.cos(t * math.pi * 2) * 1.1).toStringAsFixed(1)),
        ),
      );
    }

    // Fill 6 more days hourly for the "أسبوع" filter in Readings screen
    for (int h = 25; h <= 24 * 7; h++) {
      final wave = math.sin(h * 0.3);
      history.add(
        SensorReading(
          ts: now.subtract(Duration(hours: h)),
          temp: double.parse((26.6 + wave * 1.5).toStringAsFixed(1)),
          ph: double.parse((7.5 + math.cos(h * 0.25) * 0.35).toStringAsFixed(1)),
          tds: (380 + wave * 25).roundToDouble(),
          turb: (19 + math.cos(h * 0.4) * 5).roundToDouble(),
          doNow: double.parse((5.8 + wave * 0.9).toStringAsFixed(1)),
        ),
      );
    }

    final alerts = <AlertItem>[
      AlertItem(
        id: 'alert_1',
        ts: DateTime(now.year, now.month, now.day, 10, 40),
        type: AlertCategory.doAlert,
        severity: AlertSeverity.danger,
        sensor: 'do_30min',
        value: 4.8,
        title: 'الأكسجين هيقل خلال 30 دقيقة',
        message: 'التوقع 4.8 mg/L · تم تشغيل البدال تلقائياً',
        read: false,
      ),
      AlertItem(
        id: 'alert_2',
        ts: DateTime(now.year, now.month, now.day, 9, 15),
        type: AlertCategory.sensor,
        severity: AlertSeverity.warn,
        sensor: 'tds',
        value: 420,
        title: 'TDS أعلى من الطبيعي',
        message: '420 ppm · الطبيعي أقل من 400',
        read: false,
      ),
      AlertItem(
        id: 'alert_3',
        ts: DateTime(now.year, now.month, now.day - 1, 15, 20),
        type: AlertCategory.sensor,
        severity: AlertSeverity.warn,
        sensor: 'temp',
        value: 30.6,
        title: 'درجة الحرارة أعلى من الطبيعي',
        message: '30.6 °C · الطبيعي 24 – 30',
        read: false,
      ),
      AlertItem(
        id: 'alert_4',
        ts: DateTime(now.year, now.month, now.day - 1, 18, 5),
        type: AlertCategory.sensor,
        severity: AlertSeverity.ok,
        sensor: 'all',
        value: 6.1,
        title: 'كل القراءات رجعت طبيعية',
        message: 'تم إيقاف البدال',
        read: true,
      ),
    ];

    final aeratorLog = <AeratorLogEntry>[
      AeratorLogEntry(
        id: 'log_1',
        ts: DateTime(now.year, now.month, now.day, 10, 42),
        on: true,
        reason: AeratorMode.auto,
        doValue: 4.6,
      ),
      AeratorLogEntry(
        id: 'log_2',
        ts: DateTime(now.year, now.month, now.day, 6, 15),
        on: false,
        reason: AeratorMode.auto,
        doValue: 5.6,
      ),
    ];

    // Seed realistic manual daily water entries (m³) for current + past 3 weeks.
    final today = DateTime(now.year, now.month, now.day);
    final manualWaterByDay = <String, double>{};
    for (int w = 0; w < 4; w++) {
      final sat = WeeklyReportData.saturdayFor(now, weekOffset: w);
      for (int i = 0; i < 7; i++) {
        final d = sat.add(Duration(days: i));
        if (d.isAfter(today)) continue;
        final val = 4.2 + ((d.day + i * 2 + w) % 5) * 0.6;
        manualWaterByDay[WeeklyReportData.dayKey(d)] =
            double.parse(val.toStringAsFixed(1));
      }
    }

    return PondState(
      pondId: AppConfig.defaultPondId,
      name: 'حوض رقم 1',
      device: DeviceInfo(
        id: 'ESP32-01',
        online: true,
        lastSeen: now.subtract(const Duration(seconds: 5)),
      ),
      live: SensorReading(
        ts: now,
        temp: 27.4,
        ph: 7.6,
        tds: 420,
        turb: 18,
      ),
      ai: AiPrediction(
        doNow: 6.2,
        do30Min: 4.8,
        waterQuality: WaterQualityLevel.medium,
        ts: now,
      ),
      history: history,
      aerator: AeratorState(
        mode: AeratorMode.auto,
        manualOn: false,
        state: true,
        startBelow: 4.5,
        stopAt: 5.5,
        log: aeratorLog,
        todayRunDuration: const Duration(hours: 1, minutes: 20),
      ),
      thresholds: const Thresholds(),
      alerts: alerts,
      aeratorPowerKw: 0.75,
      manualWaterByDay: manualWaterByDay,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.close();
  }
}
