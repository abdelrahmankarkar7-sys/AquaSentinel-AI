import 'aerator_state.dart';
import 'alert_model.dart';
import 'pond_reading.dart';
import 'thresholds_model.dart';

/// Complete snapshot of a monitored fish-farm pond.
class PondState {
  const PondState({
    required this.pondId,
    required this.name,
    required this.device,
    required this.live,
    required this.ai,
    required this.history,
    required this.aerator,
    required this.thresholds,
    required this.alerts,
    this.aeratorPowerKw = 0.75,
    this.manualWaterByDay = const {},
  });

  final String pondId;
  final String name;
  final DeviceInfo device;
  final SensorReading live;
  final AiPrediction ai;
  final List<SensorReading> history;
  final AeratorState aerator;
  final Thresholds thresholds;
  final List<AlertItem> alerts;

  /// Real aerator motor power in kW (defaults to 0.75 kW, editable in Settings).
  final double aeratorPowerKw;

  /// Manual daily water consumption in m³ keyed by `yyyy-MM-dd`.
  final Map<String, double> manualWaterByDay;

  int get unreadAlertsCount => alerts.where((a) => !a.read).length;

  bool get hasLowOxygenForecast => ai.do30Min < aerator.startBelow;

  bool get isDeviceOnline =>
      device.online &&
      DateTime.now().difference(device.lastSeen).inSeconds <= 30;

  PondState copyWith({
    String? pondId,
    String? name,
    DeviceInfo? device,
    SensorReading? live,
    AiPrediction? ai,
    List<SensorReading>? history,
    AeratorState? aerator,
    Thresholds? thresholds,
    List<AlertItem>? alerts,
    double? aeratorPowerKw,
    Map<String, double>? manualWaterByDay,
  }) {
    return PondState(
      pondId: pondId ?? this.pondId,
      name: name ?? this.name,
      device: device ?? this.device,
      live: live ?? this.live,
      ai: ai ?? this.ai,
      history: history ?? this.history,
      aerator: aerator ?? this.aerator,
      thresholds: thresholds ?? this.thresholds,
      alerts: alerts ?? this.alerts,
      aeratorPowerKw: aeratorPowerKw ?? this.aeratorPowerKw,
      manualWaterByDay: manualWaterByDay ?? this.manualWaterByDay,
    );
  }
}
