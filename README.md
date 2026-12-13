# AquaSentinel AI

**AI-Powered Smart Aquaculture Monitoring and Control System**

تطبيق Flutter لمراقبة أحواض الاستزراع السمكي باللغة العربية (**RTL**)، متصل بوحدة **ESP32** لقياس أربعة حساسات فيزيائية (`Temperature`, `pH`, `TDS`, `Turbidity`) وتقدير وتوقّع نسبة الأكسجين المذاب (`DO`) عبر نموذج ذكاء اصطناعي مع التحكم التلقائي واليدوي في البدّال.

---

## Project Structure

- `lib/core/` — Design tokens (`AppColors`, `AppTheme`), sensor metadata (`SensorCatalog`), configuration (`AppConfig`), formatters, and `AlertEvaluator` (with 15-minute cooldown).
- `lib/data/` — Models, `MockPondRepository` / `MockAuthRepository`, `FirebasePondRepository` / `FirebaseAuthRepository`, and `NotificationService`.
- `lib/providers/` — Riverpod providers wiring repositories and UI state.
- `lib/widgets/` — `WaveHeader`, `AuthWaveHeader`, `FloatingBottomNav`, `AppCard`, `StatusChip`, `DoRingGauge`, and offline/loading/empty states.
- `lib/features/` — `splash`, `auth`, `shell`, `dashboard`, `sensor_detail`, `oxygen`, `aerator`, `alerts`, `readings`, `settings`.

---

## Assets Setup

Make sure the three required image files are placed in `assets/`:

- `assets/sea-waves.jpg`
- `assets/logo-icon.png`
- `assets/logo-badge.png`

---

## Running in Mock Mode (Demo / Default)

Out of the box, the app runs on realistic slowly-changing mock data (`AppConfig.useMockData = true`), so every screen, chart, aerator toggle, threshold editor, and CSV export works without Firebase or hardware:

```bash
flutter pub get
flutter run
```

---

## Switching from Mock Data to Live Firebase

1. **Create a Firebase project** in the [Firebase Console](https://console.firebase.google.com/):
   - Enable **Authentication** → Email/Password provider.
   - Enable **Realtime Database** and structure nodes under `/ponds/{pondId}/` and `/users/{uid}` as specified in `AGENT_BRIEF.md`.
   - Enable **Cloud Messaging (FCM)** for push notifications.

2. **Configure FlutterFire**:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Then update `lib/main.dart` to pass `options: DefaultFirebaseOptions.currentPlatform` to `Firebase.initializeApp(...)` (after importing `firebase_options.dart`).

3. **Flip the flag** in `lib/core/config/app_config.dart`:
   ```dart
   static const bool useMockData = false;
   ```

4. **Run on Android**:
   ```bash
   flutter run -d android
   ```
