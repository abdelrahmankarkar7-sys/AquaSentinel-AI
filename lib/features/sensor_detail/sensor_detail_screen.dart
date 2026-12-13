import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/sensor_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/thresholds_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';

/// Sensor detail screen (`تفاصيل الحساس`) matching `design/Sensor.html`.
class SensorDetailScreen extends ConsumerStatefulWidget {
  const SensorDetailScreen({super.key, this.initialSensor});

  final SensorType? initialSensor;

  @override
  ConsumerState<SensorDetailScreen> createState() => _SensorDetailScreenState();
}

class _SensorDetailScreenState extends ConsumerState<SensorDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialSensor != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(selectedSensorProvider.notifier).state =
              widget.initialSensor!;
        }
      });
    }
  }

  double _extract(SensorReading r, SensorType type) => switch (type) {
        SensorType.temp => r.temp,
        SensorType.ph => r.ph,
        SensorType.tds => r.tds,
        SensorType.turb => r.turb,
      };

  @override
  Widget build(BuildContext context) {
    final pondAsync = ref.watch(pondStreamProvider);
    final selected = ref.watch(selectedSensorProvider);
    final meta = SensorCatalog.byType(selected);

    return Scaffold(
      backgroundColor: AppColors.bodyBg,
      body: Column(
        children: [
          WaveHeader(
            showBackButton: true,
            subtitle: pondAsync.valueOrNull?.name ?? 'حوض رقم 1',
            title: 'تفاصيل الحساس',
          ),
          Expanded(
            child: pondAsync.when(
              loading: () => const LoadingStateView(),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'تعذر تحميل تفاصيل الحساس',
                  subtitle: err.toString(),
                ),
              ),
              data: (pond) => _buildBody(context, pond, meta),
            ),
          ),
        ],
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: 0,
        unreadAlertsCount: pondAsync.valueOrNull?.unreadAlertsCount ?? 0,
        onTap: (index) {
          ref.read(bottomNavIndexProvider.notifier).state = index;
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PondState pond,
    SensorMetadata meta,
  ) {
    final currentValue = _extract(pond.live, meta.type);
    final status = pond.thresholds.evaluateSensor(meta.type, currentValue);
    final fg = status == ReadingStatus.ok
        ? AppColors.statusOkFg
        : AppColors.statusWarnFg;
    final bg = status == ReadingStatus.ok
        ? AppColors.statusOkBg
        : AppColors.statusWarnBg;

    final cutoff24h = DateTime.now().subtract(const Duration(hours: 24));
    final series24h = pond.history
        .where((r) => !r.ts.isBefore(cutoff24h))
        .toList()
        .reversed
        .toList();

    final values24h = series24h.isEmpty
        ? [currentValue]
        : series24h.map((r) => _extract(r, meta.type)).toList();
    final minReading = values24h.reduce(math.min);
    final maxReading = values24h.reduce(math.max);
    final avgReading =
        values24h.reduce((a, b) => a + b) / values24h.length;

    final loLimit = pond.thresholds.minFor(meta.type);
    final hiLimit = pond.thresholds.maxFor(meta.type);
    final markerPct = pond.thresholds.markerPercent(meta.type, currentValue);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!pond.isDeviceOnline) ...[
            OfflineDeviceBanner(deviceId: pond.device.id),
            const SizedBox(height: 10),
          ],
          SegmentedToggle<SensorType>(
            options: SensorCatalog.all
                .map((m) => SegmentOption(value: m.type, label: m.shortAr))
                .toList(),
            selected: meta.type,
            onChanged: (next) =>
                ref.read(selectedSensorProvider.notifier).state = next,
            minHeight: 42,
            fontSize: 14,
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                        children: [
                          TextSpan(text: '${meta.nameAr} · '),
                          TextSpan(text: meta.nameEn),
                        ],
                      ),
                    ),
                    StatusChip(
                      label: status.labelAr,
                      foreground: fg,
                      background: bg,
                      showDot: false,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: meta.formatValue(currentValue),
                            style: const TextStyle(
                              fontSize: 50,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (meta.unit.isNotEmpty)
                            TextSpan(
                              text: ' ${meta.unit}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _RangeMarkerBar(percent: markerPct, markerColor: fg),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الحد الأدنى ${meta.formatValue(loLimit)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      'الحد الأقصى ${meta.formatValue(hiLimit)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'آخر 24 ساعة',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'كل 5 دقايق',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 132,
                  child: _Sensor24hChart(
                    values: values24h,
                    minThreshold: meta.type == SensorType.tds ||
                            meta.type == SensorType.turb
                        ? null
                        : loLimit,
                    maxThreshold: hiLimit,
                    minY: meta.chartMinY,
                    maxY: meta.chartMaxY,
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('من 24 ساعة',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                    Text('من 12 ساعة',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                    Text('الآن',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatBox(
                label: 'أقل قراءة',
                value: meta.formatValue(minReading),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'المتوسط',
                value: meta.formatValue(avgReading),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'أعلى قراءة',
                value: meta.formatValue(maxReading),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider, width: 1.2),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.memory_rounded,
                  size: 20,
                  color: AppColors.linkBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'مصدر القراءة: ${pond.device.id} · ${meta.hardwareId}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  pond.isDeviceOnline ? 'متصل' : 'غير متصل',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pond.isDeviceOnline
                        ? AppColors.statusOkFg
                        : AppColors.statusDangerFg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeMarkerBar extends StatelessWidget {
  const _RangeMarkerBar({
    required this.percent,
    required this.markerColor,
  });

  final double percent;
  final Color markerColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final markerX = ((percent / 100) * width).clamp(9.0, width - 9.0);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Positioned(
                left: width * 0.1,
                right: width * 0.1,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.statusOkBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Positioned(
                right: markerX - 9,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: markerColor,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Sensor24hChart extends StatelessWidget {
  const _Sensor24hChart({
    required this.values,
    required this.minThreshold,
    required this.maxThreshold,
    required this.minY,
    required this.maxY,
  });

  final List<double> values;
  final double? minThreshold;
  final double maxThreshold;
  final double minY;
  final double maxY;

  @override
  Widget build(BuildContext context) {
    final dataMin = values.reduce(math.min);
    final dataMax = values.reduce(math.max);
    final effectiveMinY =
        math.min(minY, math.min(dataMin, minThreshold ?? dataMin) - 1);
    final effectiveMaxY =
        math.max(maxY, math.max(dataMax, maxThreshold) + 1);

    // Downsample slightly if > 72 points for crisp curves.
    final step = math.max(1, values.length ~/ 48);
    final sampled = <FlSpot>[];
    for (int i = 0; i < values.length; i += step) {
      sampled.add(FlSpot(i.toDouble(), values[i]));
    }
    if (sampled.last.x != (values.length - 1).toDouble()) {
      sampled.add(FlSpot((values.length - 1).toDouble(), values.last));
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LineChart(
        LineChartData(
          minY: effectiveMinY,
          maxY: effectiveMaxY,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: maxThreshold,
                color: AppColors.statusWarnFg.withValues(alpha: 0.7),
                strokeWidth: 1.2,
                dashArray: [4, 4],
              ),
              if (minThreshold != null)
                HorizontalLine(
                  y: minThreshold!,
                  color: AppColors.statusWarnFg.withValues(alpha: 0.7),
                  strokeWidth: 1.2,
                  dashArray: [4, 4],
                ),
            ],
          ),
          lineBarsData: [
            LineChartBarData(
              spots: sampled,
              isCurved: true,
              color: AppColors.linkBlue,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.softBlueBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
