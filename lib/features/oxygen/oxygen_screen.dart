import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/sensor_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/pond_state.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/do_ring_gauge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';

/// Dissolved Oxygen estimation & 30-minute forecast screen (`الأكسجين`) matching `design/Oxygen.html`.
class OxygenScreen extends ConsumerWidget {
  const OxygenScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pondAsync = ref.watch(pondStreamProvider);

    return Column(
      children: [
        if (showHeader)
          WaveHeader(
            subtitle: 'Dissolved Oxygen · DO',
            title: 'نسبة الأكسجين',
            actions: [
              HeaderActionButton(
                icon: Icons.notifications_none_rounded,
                semanticLabel:
                    (pondAsync.valueOrNull?.unreadAlertsCount ?? 0) > 0
                        ? 'الإنذارات، ${pondAsync.valueOrNull!.unreadAlertsCount} جديدة'
                        : 'الإنذارات',
                showUnreadDot:
                    (pondAsync.valueOrNull?.unreadAlertsCount ?? 0) > 0,
                onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 3,
              ),
            ],
          ),
        Expanded(
          child: pondAsync.when(
            loading: () => const LoadingStateView(),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'تعذر تحميل بيانات الأكسجين',
                subtitle: err.toString(),
              ),
            ),
            data: (pond) => _OxygenBody(pond: pond),
          ),
        ),
      ],
    );
  }
}

class _OxygenBody extends StatelessWidget {
  const _OxygenBody({required this.pond});

  final PondState pond;

  @override
  Widget build(BuildContext context) {
    final doNow = pond.ai.doNow;
    final do30 = pond.ai.do30Min;
    final startBelow = pond.aerator.startBelow;
    final dangerLine = pond.thresholds.doDanger;
    final isForecastLow = do30 < startBelow;
    final isDangerNow = doNow < dangerLine;

    final qualityChipFg = switch (pond.ai.waterQuality) {
      WaterQualityLevel.good => AppColors.statusOkFg,
      WaterQualityLevel.medium => AppColors.statusOkFg,
      WaterQualityLevel.bad => AppColors.statusDangerFg,
    };
    final qualityChipBg = switch (pond.ai.waterQuality) {
      WaterQualityLevel.good => AppColors.statusOkBg,
      WaterQualityLevel.medium => AppColors.statusOkBg,
      WaterQualityLevel.bad => AppColors.statusDangerBg,
    };

    // Last 2 hours of DO estimates (~24 points at 5-min cadence).
    final cutoff = DateTime.now().subtract(const Duration(hours: 2));
    final pastDo = pond.history
        .where((r) => !r.ts.isBefore(cutoff) && r.doNow != null)
        .map((r) => r.doNow!)
        .toList()
        .reversed
        .toList();
    if (pastDo.isEmpty) {
      pastDo.addAll([6.5, 6.4, 6.3, doNow]);
    } else if ((pastDo.last - doNow).abs() > 0.05) {
      pastDo[pastDo.length - 1] = doNow;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!pond.isDeviceOnline) ...[
            OfflineDeviceBanner(deviceId: pond.device.id),
            const SizedBox(height: 10),
          ],
          AppCard(
            radius: 24,
            borderColor: AppColors.primary,
            borderWidth: 1.5,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                DoRingGauge(
                  value: doNow,
                  size: 128,
                  ringColor: isDangerNow
                      ? AppColors.statusDangerFg
                      : AppColors.primary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'القيمة الحالية (تقدير النموذج)',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusChip(
                        label: pond.ai.waterQuality == WaterQualityLevel.bad
                            ? 'خطر'
                            : 'مقبول',
                        foreground: qualityChipFg,
                        background: qualityChipBg,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'بعد 30 دقيقة',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '${do30.toStringAsFixed(1)} ${pond.ai.isDropping ? '↓' : '↑'}',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: isForecastLow
                                  ? AppColors.statusWarnFg
                                  : AppColors.statusOkFg,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isForecastLow || isDangerNow) ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDangerNow
                    ? AppColors.statusDangerBg
                    : AppColors.statusWarnBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDangerNow
                      ? AppColors.statusDangerFg.withValues(alpha: 0.4)
                      : AppColors.statusWarnBorder,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: isDangerNow
                        ? AppColors.statusDangerFg
                        : AppColors.statusWarnFg,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDangerNow
                              ? 'تحذير: الأكسجين في مستوى الخطر'
                              : 'تنبيه: الأكسجين هيقل',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDangerNow
                                ? AppColors.statusDangerFg
                                : AppColors.statusWarnText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'التوقع قرّب من حد تشغيل البدال (${startBelow.toStringAsFixed(1)}) · ${pond.aerator.state ? 'تم تشغيل البدال تلقائياً' : 'يرجى متابعة البدال'}',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: isDangerNow
                                ? AppColors.statusDangerFg
                                : AppColors.statusWarnText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'آخر ساعتين + التوقع',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        'mg/L',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 132,
                  child: _OxygenForecastChart(
                    pastValues: pastDo,
                    forecast30Min: do30,
                    startBelow: startBelow,
                    dangerLine: dangerLine,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    const _LegendItem(
                      label: 'تقدير',
                      color: AppColors.linkBlue,
                      isDashed: false,
                    ),
                    const _LegendItem(
                      label: 'توقّع',
                      color: AppColors.statusWarnFg,
                      isDashed: false,
                    ),
                    _LegendItem(
                      label: 'تشغيل البدال ${startBelow.toStringAsFixed(1)}',
                      color: AppColors.primary,
                      isDashed: true,
                    ),
                    _LegendItem(
                      label: 'خطر ${dangerLine.toStringAsFixed(1)}',
                      color: AppColors.statusDangerFg,
                      isDashed: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'الأكسجين بيتحسب من الحساسات دي',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _InputSensorTile(
                      meta: SensorCatalog.temp,
                      value: pond.live.temp,
                    ),
                    const SizedBox(width: 8),
                    _InputSensorTile(
                      meta: SensorCatalog.ph,
                      value: pond.live.ph,
                    ),
                    const SizedBox(width: 8),
                    _InputSensorTile(
                      meta: SensorCatalog.tds,
                      value: pond.live.tds,
                    ),
                    const SizedBox(width: 8),
                    _InputSensorTile(
                      meta: SensorCatalog.turb,
                      value: pond.live.turb,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OxygenForecastChart extends StatelessWidget {
  const _OxygenForecastChart({
    required this.pastValues,
    required this.forecast30Min,
    required this.startBelow,
    required this.dangerLine,
  });

  final List<double> pastValues;
  final double forecast30Min;
  final double startBelow;
  final double dangerLine;

  @override
  Widget build(BuildContext context) {
    final nowX = (pastValues.length - 1).toDouble();
    final forecastSteps = math.max(3, pastValues.length ~/ 3);
    final endX = nowX + forecastSteps;

    final pastSpots = [
      for (int i = 0; i < pastValues.length; i++)
        FlSpot(i.toDouble(), pastValues[i]),
    ];

    final nowVal = pastValues.last;
    final forecastSpots = <FlSpot>[
      for (int i = 0; i <= forecastSteps; i++)
        FlSpot(
          nowX + i,
          nowVal + (forecast30Min - nowVal) * math.sin((i / forecastSteps) * math.pi / 2),
        ),
    ];

    final allY = [...pastValues, forecast30Min, startBelow, dangerLine];
    final minY = (allY.reduce(math.min) - 0.8).clamp(0.0, 10.0);
    final maxY = (allY.reduce(math.max) + 0.8).clamp(4.0, 12.0);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          LineChart(
            LineChartData(
              minX: 0,
              maxX: endX,
              minY: minY,
              maxY: maxY,
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              rangeAnnotations: RangeAnnotations(
                horizontalRangeAnnotations: [
                  HorizontalRangeAnnotation(
                    y1: minY,
                    y2: dangerLine,
                    color: AppColors.statusDangerFg.withValues(alpha: 0.14),
                  ),
                ],
              ),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: dangerLine,
                    color: AppColors.statusDangerFg,
                    strokeWidth: 1.2,
                    dashArray: [4, 4],
                  ),
                  HorizontalLine(
                    y: startBelow,
                    color: AppColors.primary,
                    strokeWidth: 1.5,
                    dashArray: [2, 5],
                  ),
                ],
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: pastSpots,
                  isCurved: true,
                  color: AppColors.linkBlue,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    checkToShowDot: (spot, _) => spot.x == nowX,
                    getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                      radius: 5,
                      color: AppColors.linkBlue,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                ),
                LineChartBarData(
                  spots: forecastSpots,
                  isCurved: true,
                  color: AppColors.statusWarnFg,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dashArray: [6, 6],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    required this.isDashed,
  });

  final String label;
  final Color color;
  final bool isDashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: isDashed ? 2 : 3,
          decoration: BoxDecoration(
            color: isDashed ? Colors.transparent : color,
            border: isDashed ? Border(top: BorderSide(color: color, width: 2)) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _InputSensorTile extends StatelessWidget {
  const _InputSensorTile({required this.meta, required this.value});

  final SensorMetadata meta;
  final double value;

  @override
  Widget build(BuildContext context) {
    final unitText = meta.unit.isEmpty ? '' : ' ${meta.unit}';
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.softBlueBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(meta.icon, size: 18, color: AppColors.linkBlue),
            const SizedBox(height: 4),
            Text(
              meta.shortAr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Directionality(
              textDirection: TextDirection.ltr,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${meta.formatValue(value)}$unitText',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
