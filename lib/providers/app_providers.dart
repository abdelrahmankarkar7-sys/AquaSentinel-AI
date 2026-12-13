import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/constants/sensor_meta.dart';
import '../data/models/alert_model.dart';
import '../data/models/pond_state.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/firebase_auth_repository.dart';
import '../data/repositories/firebase_pond_repository.dart';
import '../data/repositories/mock_pond_repository.dart';
import '../data/repositories/pond_repository.dart';

/// Overridden in `main.dart` with the initialized [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppConfig.useMockData
      ? MockAuthRepository(prefs)
      : FirebaseAuthRepository();
});

final pondRepositoryProvider = Provider<PondRepository>((ref) {
  final repo = AppConfig.useMockData
      ? MockPondRepository()
      : FirebasePondRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

final activePondIdProvider = StateProvider<String>((ref) {
  return AppConfig.defaultPondId;
});

final pondStreamProvider = StreamProvider<PondState>((ref) {
  final repo = ref.watch(pondRepositoryProvider);
  final pondId = ref.watch(activePondIdProvider);
  return repo.watchPond(pondId);
});

final currentUserProvider = StreamProvider<UserProfile?>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  return auth.authStateChanges();
});

/// Bottom navigation index inside [MainShellScreen].
final bottomNavIndexProvider = StateProvider<int>((ref) => 0);

/// Selected sensor on [SensorDetailScreen].
final selectedSensorProvider = StateProvider<SensorType>((ref) => SensorType.temp);

/// Notification preferences state (persisted in-memory / SharedPreferences).
final notificationSettingsProvider =
    StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  (ref) => NotificationSettingsNotifier(),
);

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  NotificationSettingsNotifier() : super(const NotificationSettings());

  void togglePush() {
    state = state.copyWith(pushEnabled: !state.pushEnabled);
  }

  void toggleOxygenSound() {
    state = state.copyWith(oxygenSoundEnabled: !state.oxygenSoundEnabled);
  }
}
