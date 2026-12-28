import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/config/app_config.dart';
import '../models/alert_model.dart';

/// Top-level handler required by `firebase_messaging` for background messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // System tray notifications are displayed automatically by FCM when `notification`
  // payload is present; data-only payloads can be handled here if needed.
}

/// Manages real OS-level heads-up notifications (status bar / lock screen)
/// via `flutter_local_notifications` and Firebase Cloud Messaging (FCM).
class NotificationService {
  NotificationService._();

  static const String _highChannelId = 'aquasentinel_alerts_high';
  static const String _silentChannelId = 'aquasentinel_alerts_silent';

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _nextId = 100;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _local.initialize(
        const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        ),
      );

      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _highChannelId,
            'تنبيهات AquaSentinel المهمة',
            description: 'إشعارات انخفاض الأكسجين وقراءات الحساسات بالصوت',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _silentChannelId,
            'تنبيهات AquaSentinel الصامتة',
            description: 'إشعارات القراءات بدون صوت',
            importance: Importance.high,
            playSound: false,
            enableVibration: true,
          ),
        );
      }

      if (!AppConfig.useMockData) {
        await _initializeFcm();
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  static Future<void> _initializeFcm() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    messaging.subscribeToTopic('pond_alerts').catchError((Object e) {
      debugPrint('FCM topic subscription skipped: $e');
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final n = message.notification;
      final title = n?.title ?? (message.data['title'] as String?) ?? 'AquaSentinel AI';
      final body = n?.body ?? (message.data['body'] as String?) ?? '';
      showSystemNotification(
        title: title,
        body: body,
        playSound: true,
      );
    });
  }

  static Future<void> showAlert(
    AlertItem alert, {
    required bool playSound,
  }) async {
    final prefix = switch (alert.severity) {
      AlertSeverity.danger => '⚠ ',
      AlertSeverity.warn => '⚠ ',
      AlertSeverity.ok => '✓ ',
    };

    await showSystemNotification(
      title: '$prefix${alert.title}',
      body: alert.message,
      playSound: playSound,
    );
  }

  static Future<void> showSystemNotification({
    required String title,
    required String body,
    bool playSound = true,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    try {
      final channelId = playSound ? _highChannelId : _silentChannelId;
      final channelName = playSound
          ? 'تنبيهات AquaSentinel المهمة'
          : 'تنبيهات AquaSentinel الصامتة';

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.max,
          priority: Priority.high,
          playSound: playSound,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: playSound,
        ),
      );

      await _local.show(_nextId++, title, body, details);
    } catch (e) {
      debugPrint('showSystemNotification failed: $e');
    }
  }
}
