import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/sensor_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/thresholds_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/do_ring_gauge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';
import '../sensor_detail/sensor_detail_screen.dart';
import '../settings/settings_screen.dart';

/// Main dashboard screen (`الرئيسية`) matching `design/Dashboard.html`.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pondAsync = ref.watch(pondStreamProvider);

    return pondAsync.when(
      loading: () => Column(
        children: [
          if (showHeader)
            const WaveHeader(title: 'حوض رقم 1', subtitle: 'أهلاً بيك'),
          const Expanded(child: LoadingStateView()),
        ],
      ),
      error: (err, _) => Column(
        children: [
          if (showHeader)
            const WaveHeader(title: 'حوض رقم 1', subtitle: 'أهلاً بيك'),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'تعذر تحميل بيانات الحوض',
                  subtitle: err.toString(),
                ),
              ),
            ),
          ),
        ],
      ),
      data: (pond) => _DashboardContent(pond: pond, showHeader: showHeader),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.pond, required this.showHeader});

  final PondState pond;
  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull ??
        ref.watch(authRepositoryProvider).currentUser;
    final hasName = user != null && user.name.isNotEmpty;
    final hasFarm = user != null && user.farmName.isNotEmpty;
    final greeting = hasName
        ? (hasFarm ? 'أهلاً ${user.name} · ${user.farmName}' : 'أهلاً ${user.name}')
        : 'أهلاً بيك';

    return Column(
      children: [
        if (showHeader)
          WaveHeader(
            subtitle: greeting,
            title: pond.name,
            actions: [
              HeaderActionButton(
                icon: Icons.notifications_none_rounded,
                semanticLabel: pond.unreadAlertsCount > 0
                    ? 'الإنذارات، ${pond.unreadAlertsCount} جديدة'
                    : 'الإنذارات',
                showUnreadDot: pond.unreadAlertsCount > 0,
                onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 3,
              ),
              HeaderActionButton(
                icon: Icons.settings_outlined,
                semanticLabel: 'الإعدادات',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!pond.isDeviceOnline) ...[
                  OfflineDeviceBanner(
                    deviceId: pond.device.id,
                    onRetry: () => ref
                        .read(pondRepositoryProvider)
                        .setDeviceOnline(pond.pondId, true),
                  ),
                  const SizedBox(height: 10),
                ],
                if (pond.hasLowOxygenForecast) ...[
                  _LowOxygenBanner(
                    do30Min: pond.ai.do30Min,
                    onTap: () =>
                        ref.read(bottomNavIndexProvider.notifier).state = 3,
                  ),
                  const SizedBox(height: 10),
                ],
                _DoSummaryCard(
                  pond: pond,
                  onTap: () =>
                      ref.read(bottomNavIndexProvider.notifier).state = 1,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'قراءات الحساسات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: pond.isDeviceOnline
                                ? AppColors.statusOkFg
                                : AppColors.statusDangerFg,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          pond.isDeviceOnline
                              ? 'ESP32 · ${AppFormatters.formatLastSeenAgo(pond.device.lastSeen)}'
                              : 'الجهاز غير متصل',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.96,
                  children: SensorCatalog.all.map((meta) {
                    return _SensorGridCard(
                      meta: meta,
                      pond: pond,
                      onTap: () {
                        ref.read(selectedSensorProvider.notifier).state =
                            meta.type;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                SensorDetailScreen(initialSensor: meta.type),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LowOxygenBanner extends StatelessWidget {
  const _LowOxygenBanner({required this.do30Min, required this.onTap});

  final double do30Min;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.statusWarnBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.statusWarnBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: AppColors.statusWarnFg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'النموذج متوقع الأكسجين يقل لـ ${do30Min.toStringAsFixed(1)} خلال 30 دقيقة',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.statusWarnText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.statusWarnFg,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoSummaryCard extends StatelessWidget {
  const _DoSummaryCard({required this.pond, required this.onTap});

  final PondState pond;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final doNow = pond.ai.doNow;
    final do30 = pond.ai.do30Min;
    final isLowForecast = do30 < pond.aerator.startBelow;
    final isDangerNow = doNow < pond.thresholds.doDanger;

    final gaugeColor = isDangerNow
        ? AppColors.statusDangerFg
        : isLowForecast
            ? AppColors.statusWarnFg
            : AppColors.primary;

    return AppCard(
      backgroundColor: AppColors.softBlueBg,
      borderColor: AppColors.primary,
      borderWidth: 1.5,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          DoRingGauge(
            value: doNow,
            size: 84,
            ringColor: gaugeColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'الأكسجين المذاب · توقّع الذكاء الاصطناعي',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${doNow.toStringAsFixed(1)} ',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const TextSpan(
                            text: 'mg/L',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      label: 'بعد 30 د: ${do30.toStringAsFixed(1)}',
                      foreground: isLowForecast
                          ? AppColors.statusWarnFg
                          : AppColors.statusOkFg,
                      background: isLowForecast
                          ? AppColors.statusWarnBg
                          : AppColors.statusOkBg,
                    ),
                    StatusChip(
                      label: pond.aerator.state
                          ? (pond.aerator.isAuto
                              ? 'البدال شغّال تلقائي'
                              : 'البدال شغّال يدوي')
                          : 'البدال متوقف',
                      foreground: pond.aerator.state
                          ? AppColors.statusOkFg
                          : AppColors.textMuted,
                      background: pond.aerator.state
                          ? AppColors.statusOkBg
                          : AppColors.cardBg,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_left_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _SensorGridCard extends StatelessWidget {
  const _SensorGridCard({
    required this.meta,
    required this.pond,
    required this.onTap,
  });

  final SensorMetadata meta;
  final PondState pond;
  final VoidCallback onTap;

  double _valueFromReading(SensorReading r) => switch (meta.type) {
        SensorType.temp => r.temp,
        SensorType.ph => r.ph,
        SensorType.tds => r.tds,
        SensorType.turb => r.turb,
      };

  @override
  Widget build(BuildContext context) {
    final value = _valueFromReading(pond.live);
    final status = pond.thresholds.evaluateSensor(meta.type, value);
    final fg = status == ReadingStatus.ok
        ? AppColors.statusOkFg
        : AppColors.statusWarnFg;
    final bg = status == ReadingStatus.ok
        ? AppColors.statusOkBg
        : AppColors.statusWarnBg;

    // Last hour (~12 points, oldest -> newest left-to-right for sparkline).
    final recentPoints = pond.history
        .take(12)
        .map(_valueFromReading)
        .toList()
        .reversed
        .toList();

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.iconContainerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(meta.icon, size: 20, color: AppColors.linkBlue),
              ),
              StatusChip(
                label: status.shortAr,
                foreground: fg,
                background: bg,
                fontSize: 11,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meta.nameAr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    meta.nameEn,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: meta.formatValue(value),
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (meta.unit.isNotEmpty)
                              TextSpan(
                                text: ' ${meta.unit}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 62,
                height: 26,
                child: _Sparkline(points: recentPoints, color: fg),
              ),
            ],
          ),
          Text(
            pond.thresholds.normalRangeDashboardAr(meta.type),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  const _Sparkline({required this.points, required this.color});

  final List<double> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const SizedBox.shrink();

    final minVal = points.reduce((a, b) => a < b ? a : b);
    final maxVal = points.reduce((a, b) => a > b ? a : b);
    final pad = ((maxVal - minVal) * 0.25).clamp(0.3, 100.0);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LineChart(
        LineChartData(
          minY: minVal - pad,
          maxY: maxVal + pad,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (int i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i]),
              ],
              isCurved: true,
              color: color,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }
}
