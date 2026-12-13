import '../constants/sensor_meta.dart';

/// Formatting helpers for Arabic copy with LTR numbers and time labels.
class AppFormatters {
  AppFormatters._();

  static String formatTimeHm(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatTimeAr12h(DateTime dt) {
    final isPm = dt.hour >= 12;
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = isPm ? 'م' : 'ص';
    return '$h12:$m $suffix';
  }

  static String formatDayLabel(DateTime dt, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(date).inDays;
    if (diffDays == 0) return 'اليوم';
    if (diffDays == 1) return 'أمس';
    return '${dt.day}/${dt.month}';
  }

  static String formatLastSeenAgo(DateTime lastSeen, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final seconds = ref.difference(lastSeen).inSeconds.clamp(0, 999999);
    if (seconds < 60) {
      return 'منذ $seconds ث';
    }
    final minutes = seconds ~/ 60;
    if (minutes < 60) {
      return 'منذ $minutes د';
    }
    final hours = minutes ~/ 60;
    return 'منذ $hours س';
  }

  static String formatDurationShort(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    if (hours > 0) {
      return 'اشتغل $hours س $mins د';
    }
    return 'اشتغل $mins د';
  }

  static String formatSensorValue(SensorType type, double value) {
    return SensorCatalog.byType(type).formatValue(value);
  }
}
