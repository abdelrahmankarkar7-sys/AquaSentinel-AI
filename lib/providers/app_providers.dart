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

/// Notification preferences state persisted in [SharedPreferences].
final notificationSettingsProvider =
    StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  (ref) {
    final prefs = ref.watch(sharedPreferencesProvider);
    return NotificationSettingsNotifier(prefs);
  },
);

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  NotificationSettingsNotifier(this._prefs)
      : super(
          NotificationSettings(
            pushEnabled: _prefs?.getBool(_pushKey) ?? true,
            oxygenSoundEnabled: _prefs?.getBool(_soundKey) ?? true,
          ),
        );

  static const String _pushKey = 'aq_notif_push_v1';
  static const String _soundKey = 'aq_notif_sound_v1';
  final SharedPreferences? _prefs;

  void togglePush() {
    final next = !state.pushEnabled;
    state = state.copyWith(pushEnabled: next);
    _prefs?.setBool(_pushKey, next);
  }

  void toggleOxygenSound() {
    final next = !state.oxygenSoundEnabled;
    state = state.copyWith(oxygenSoundEnabled: next);
    _prefs?.setBool(_soundKey, next);
  }
}
