import 'package:aquasentinel_ai/core/constants/sensor_meta.dart';
import 'package:aquasentinel_ai/core/utils/alert_evaluator.dart';
import 'package:aquasentinel_ai/data/models/aerator_state.dart';
import 'package:aquasentinel_ai/data/models/pond_reading.dart';
import 'package:aquasentinel_ai/data/models/thresholds_model.dart';
import 'package:aquasentinel_ai/data/models/weekly_report_model.dart';
import 'package:aquasentinel_ai/data/repositories/auth_repository.dart';
import 'package:aquasentinel_ai/features/shell/main_shell_screen.dart';
import 'package:aquasentinel_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Thresholds evaluate normal and out-of-range readings', () {
    const t = Thresholds();
    expect(t.evaluateSensor(SensorType.temp, 27.4), ReadingStatus.ok);
    expect(t.evaluateSensor(SensorType.temp, 31.0), ReadingStatus.high);
    expect(t.evaluateSensor(SensorType.temp, 22.0), ReadingStatus.low);
    expect(t.evaluateSensor(SensorType.tds, 420), ReadingStatus.high);
    expect(t.evaluateSensor(SensorType.turb, 18), ReadingStatus.ok);
  });

  test('AlertEvaluator enforces 15-minute cooldown per alert key', () {
    final evaluator = AlertEvaluator();
    final t0 = DateTime(2026, 12, 7, 10, 0);
    final reading = SensorReading(
      ts: t0,
      temp: 27.4,
      ph: 7.6,
      tds: 420,
      turb: 18,
    );
    final ai = AiPrediction(
      doNow: 6.2,
      do30Min: 4.3,
      waterQuality: WaterQualityLevel.medium,
      ts: t0,
    );
    const aerator = AeratorState(
      mode: AeratorMode.auto,
      manualOn: false,
      state: true,
      startBelow: 4.5,
      stopAt: 5.5,
      log: [],
      todayRunDuration: Duration.zero,
    );

    final first = evaluator.evaluate(
      live: reading,
      ai: ai,
      thresholds: const Thresholds(),
      aerator: aerator,
      soundEnabled: true,
      now: t0,
    );
    expect(first.newAlerts.length, 2); // TDS high + DO forecast low

    final withinCooldown = evaluator.evaluate(
      live: reading,
      ai: ai,
      thresholds: const Thresholds(),
      aerator: aerator,
      soundEnabled: true,
      now: t0.add(const Duration(minutes: 5)),
    );
    expect(withinCooldown.newAlerts, isEmpty);

    final afterCooldown = evaluator.evaluate(
      live: reading,
      ai: ai,
      thresholds: const Thresholds(),
      aerator: aerator,
      soundEnabled: true,
      now: t0.add(const Duration(minutes: 16)),
    );
    expect(afterCooldown.newAlerts.length, 2);
  });

  testWidgets('App boots in Arabic RTL on Splash screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: AquaSentinelApp()),
    );
    await tester.pump();

    expect(find.text('ابدأ'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('ابدأ')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('Swiping and tapping bottom nav syncs header and pages',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MainShellScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حوض رقم 1'), findsOneWidget);

    // Swipe right in RTL PageView (800px test viewport) to go from page 0 to page 1.
    await tester.fling(find.byType(PageView), const Offset(500, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('نسبة الأكسجين'), findsOneWidget);

    // Tapping bottom nav still navigates directly.
    await tester.tap(find.text('البدال').last);
    await tester.pumpAndSettle();
    expect(find.text('يشتغل لما الأكسجين يقل عن'), findsOneWidget);

    // Tapping Weekly Report tab shows Saturday-to-Friday report & KPIs.
    await tester.tap(find.text('التقرير').last);
    await tester.pumpAndSettle();
    expect(find.text('التقرير الأسبوعي'), findsOneWidget);
    expect(find.text('كهرباء البدال'), findsOneWidget);

    // Unmount ProviderScope cleanly so MockPondRepository's periodic timer cancels.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('WeeklyReportData computes Saturday to Friday week boundaries', () {
    // Monday Dec 7, 2026 -> Saturday Dec 5 .. Friday Dec 11
    final mon = DateTime(2026, 12, 7);
    final sat = WeeklyReportData.saturdayFor(mon);
    expect(sat, DateTime(2026, 12, 5));
    expect(sat.weekday, DateTime.saturday);

    final prevSat = WeeklyReportData.saturdayFor(mon, weekOffset: 1);
    expect(prevSat, DateTime(2026, 11, 28));
  });

  test('MockAuthRepository persists session and farmer name across restarts',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final repo1 = MockAuthRepository(prefs);
    expect(repo1.currentUser, isNull);

    await repo1.register(
      name: 'أحمد منسي',
      farmName: 'مزرعة النيل',
      identifier: 'ahmed@farm.com',
      password: 'password123',
    );
    expect(repo1.currentUser?.name, 'أحمد منسي');
    expect(repo1.currentUser?.farmName, 'مزرعة النيل');

    // Simulating app restart with the same SharedPreferences
    final repo2 = MockAuthRepository(prefs);
    expect(repo2.currentUser?.email, 'ahmed@farm.com');
    expect(repo2.currentUser?.name, 'أحمد منسي');
    expect(repo2.currentUser?.farmName, 'مزرعة النيل');

    // Signing out and signing back in preserves farmer & farm names
    await repo2.signOut();
    expect(repo2.currentUser, isNull);

    final signedIn = await repo2.signIn(
      identifier: 'ahmed@farm.com',
      password: 'password123',
    );
    expect(signedIn.name, 'أحمد منسي');
    expect(signedIn.farmName, 'مزرعة النيل');
  });
}
