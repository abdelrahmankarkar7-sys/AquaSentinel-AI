/// Global application configuration flags and defaults.
class AppConfig {
  AppConfig._();

  /// Toggle between the built-in realistic mock data stream and live Firebase
  /// Realtime Database + Firebase Auth + FCM.
  ///
  /// Set to `false` once Firebase is configured via `google-services.json`.
  static const bool useMockData = false;

  /// Firebase Realtime Database URL for this project.
  static const String firebaseDatabaseUrl =
      'https://aquasentinel-ai-9b549-default-rtdb.europe-west1.firebasedatabase.app';

  /// Default pond identifier used on single-pond demo setups.
  static const String defaultPondId = 'pond_1';

  /// Minimum cooldown between repeated alerts of the same kind.
  static const Duration alertCooldown = Duration(minutes: 15);

  /// Live reading interval matching the ESP32 upload cadence.
  static const Duration liveTickInterval = Duration(seconds: 5);

  /// Threshold after which the ESP32 is considered offline.
  static const Duration deviceOfflineThreshold = Duration(seconds: 30);
}
