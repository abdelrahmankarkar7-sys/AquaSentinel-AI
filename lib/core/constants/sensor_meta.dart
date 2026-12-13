import 'package:flutter/material.dart';

/// Identifiers for the four physical ESP32 water sensors.
enum SensorType {
  temp,
  ph,
  tds,
  turb,
}

/// Static display metadata for each physical sensor.
class SensorMetadata {
  const SensorMetadata({
    required this.type,
    required this.id,
    required this.hardwareId,
    required this.nameAr,
    required this.shortAr,
    required this.nameEn,
    required this.unit,
    required this.decimals,
    required this.icon,
    required this.chartMinY,
    required this.chartMaxY,
  });

  final SensorType type;
  final String id;
  final String hardwareId;
  final String nameAr;
  final String shortAr;
  final String nameEn;
  final String unit;
  final int decimals;
  final IconData icon;
  final double chartMinY;
  final double chartMaxY;

  String formatValue(double value) => value.toStringAsFixed(decimals);
}

class SensorCatalog {
  SensorCatalog._();

  static const SensorMetadata temp = SensorMetadata(
    type: SensorType.temp,
    id: 'temp',
    hardwareId: 'TEMP-01',
    nameAr: 'درجة الحرارة',
    shortAr: 'الحرارة',
    nameEn: 'Temperature',
    unit: '°C',
    decimals: 1,
    icon: Icons.thermostat_rounded,
    chartMinY: 20,
    chartMaxY: 34,
  );

  static const SensorMetadata ph = SensorMetadata(
    type: SensorType.ph,
    id: 'ph',
    hardwareId: 'PH-01',
    nameAr: 'درجة الحموضة',
    shortAr: 'pH',
    nameEn: 'pH',
    unit: '',
    decimals: 1,
    icon: Icons.water_drop_outlined,
    chartMinY: 5.5,
    chartMaxY: 9.5,
  );

  static const SensorMetadata tds = SensorMetadata(
    type: SensorType.tds,
    id: 'tds',
    hardwareId: 'TDS-01',
    nameAr: 'الأملاح الذائبة',
    shortAr: 'TDS',
    nameEn: 'TDS',
    unit: 'ppm',
    decimals: 0,
    icon: Icons.grain_rounded,
    chartMinY: 250,
    chartMaxY: 500,
  );

  static const SensorMetadata turb = SensorMetadata(
    type: SensorType.turb,
    id: 'turb',
    hardwareId: 'TURB-01',
    nameAr: 'عكارة المياه',
    shortAr: 'العكارة',
    nameEn: 'Turbidity',
    unit: 'NTU',
    decimals: 0,
    icon: Icons.waves_rounded,
    chartMinY: 0,
    chartMaxY: 70,
  );

  static const List<SensorMetadata> all = [temp, ph, tds, turb];

  static SensorMetadata byType(SensorType type) {
    return switch (type) {
      SensorType.temp => temp,
      SensorType.ph => ph,
      SensorType.tds => tds,
      SensorType.turb => turb,
    };
  }
}
