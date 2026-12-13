import '../models/aerator_state.dart';
import '../models/pond_state.dart';
import '../models/thresholds_model.dart';
import '../models/weekly_report_model.dart';

/// Contract implemented by both [MockPondRepository] and [FirebasePondRepository].
abstract class PondRepository {
  Stream<PondState> watchPond(String pondId);

  Future<void> setAeratorMode(String pondId, AeratorMode mode);

  Future<void> setManualAeratorPower(String pondId, bool on);

  Future<void> updateAeratorThresholds(
    String pondId, {
    required double startBelow,
    required double stopAt,
  });

  Future<void> updateThresholds(String pondId, Thresholds thresholds);

  Future<void> updateAeratorPowerKw(String pondId, double powerKw);

  Future<void> setManualWaterUsage(
    String pondId,
    DateTime day,
    double cubicMeters,
  );

  WeeklyReportData buildWeeklyReport(PondState pond, {int weekOffset = 0});

  Future<void> markAllAlertsRead(String pondId);

  Future<void> pairDevice(String pondId, String deviceId);

  /// Debug/demo helper to simulate offline/online transitions when desired.
  Future<void> setDeviceOnline(String pondId, bool online) async {}

  void dispose();
}
