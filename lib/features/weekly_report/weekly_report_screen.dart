import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/weekly_report_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';
import '../settings/settings_screen.dart';

/// Selected week offset (`0` = current Sat–Fri week, `1` = previous week, etc.).
final weeklyReportOffsetProvider = StateProvider<int>((ref) => 0);

Future<void> exportWeeklyReportCsv(
  BuildContext context,
  PondState pond,
  WeeklyReportData report,
) async {
  try {
    final buffer = StringBuffer()
      ..writeln('day_ar,date,aerator_hours,electricity_kwh,water_m3,alerts_count');
    for (final d in report.days) {
      buffer.writeln(
        '${d.dayNameAr},'
        '${WeeklyReportData.dayKey(d.date)},'
        '${d.aeratorHours.toStringAsFixed(2)},'
        '${d.electricityKwh(report.aeratorPowerKw).toStringAsFixed(2)},'
        '${d.waterM3.toStringAsFixed(1)},'
        '${d.alertsCount}',
      );
    }
    buffer.writeln();
    buffer.writeln('metric,average,unit,normal_pct,high_pct,low_pct');
    for (final m in report.distributions) {
      buffer.writeln(
        '${m.labelAr},'
        '${m.formattedAverage},'
        '${m.unit},'
        '${m.normalPct.toStringAsFixed(1)},'
        '${m.highPct.toStringAsFixed(1)},'
        '${m.lowPct.toStringAsFixed(1)}',
      );
    }

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/aquasentinel_weekly_report_$stamp.csv');
    await file.writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      text: 'التقرير الأسبوعي ${pond.name} — AquaSentinel AI',
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تعذر تصدير التقرير: $e'),
        backgroundColor: AppColors.statusDangerFg,
      ),
    );
  }
}

/// Saturday-to-Friday weekly report screen (`التقرير الأسبوعي`).
class WeeklyReportScreen extends ConsumerWidget {
  const WeeklyReportScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pondAsync = ref.watch(pondStreamProvider);
    final weekOffset = ref.watch(weeklyReportOffsetProvider);
    final repo = ref.watch(pondRepositoryProvider);

    return Column(
      children: [
        if (showHeader)
          WaveHeader(
            subtitle: pondAsync.valueOrNull?.name ?? 'حوض رقم 1',
            title: 'التقرير الأسبوعي',
            actions: [
              HeaderActionButton(
                icon: Icons.download_rounded,
                semanticLabel: 'تصدير التقرير',
                solidWhite: true,
                onTap: () {
                  final pond = pondAsync.valueOrNull;
                  if (pond != null) {
                    final report =
                        repo.buildWeeklyReport(pond, weekOffset: weekOffset);
                    exportWeeklyReportCsv(context, pond, report);
                  }
                },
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
                title: 'تعذر تحميل التقرير الأسبوعي',
                subtitle: err.toString(),
              ),
            ),
            data: (pond) {
              final report =
                  repo.buildWeeklyReport(pond, weekOffset: weekOffset);
              return _WeeklyReportBody(
                pond: pond,
                report: report,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WeeklyReportBody extends ConsumerWidget {
  const _WeeklyReportBody({
    required this.pond,
    required this.report,
  });

  final PondState pond;
  final WeeklyReportData report;

  static const List<Color> _dayColors = [
    Color(0xFF1B7FB8), // السبت
    Color(0xFF89CFF0), // الأحد
    Color(0xFF23854A), // الاثنين
    Color(0xFF90E4A6), // الثلاثاء
    Color(0xFFA35F00), // الأربعاء
    Color(0xFFFFC15E), // الخميس
    Color(0xFF0A4B78), // الجمعة
  ];

  String _weekLabel(int offset) {
    if (offset == 0) return 'الأسبوع الحالي';
    if (offset == 1) return 'الأسبوع اللي فات';
    if (offset == 2) return 'من أسبوعين';
    return 'من $offset أسابيع';
  }

  String _formatDateShort(DateTime d) => '${d.day}/${d.month}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offset = report.weekOffset;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!pond.isDeviceOnline) ...[
            OfflineDeviceBanner(deviceId: pond.device.id),
            const SizedBox(height: 10),
          ],
          // Week switcher (Saturday -> Friday)
          AppCard(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: offset < 8
                      ? () => ref
                          .read(weeklyReportOffsetProvider.notifier)
                          .state = offset + 1
                      : null,
                  tooltip: 'الأسبوع اللي فات',
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: AppColors.textPrimary,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _weekLabel(offset),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'السبت ${_formatDateShort(report.weekStart)} – الجمعة ${_formatDateShort(report.weekEnd)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: offset > 0
                      ? () => ref
                          .read(weeklyReportOffsetProvider.notifier)
                          .state = offset - 1
                      : null,
                  tooltip: 'الأسبوع التالي',
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: offset > 0
                      ? AppColors.textPrimary
                      : AppColors.textMuted.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 4 Quick KPI Numbers
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _KpiTile(
                icon: Icons.bolt_rounded,
                iconColor: AppColors.statusWarnFg,
                iconBg: AppColors.statusWarnBg,
                label: 'كهرباء البدال',
                valueLtr: report.totalElectricityKwh.toStringAsFixed(1),
                unitLtr: 'kWh',
                footnote: 'القدرة ${report.aeratorPowerKw.toStringAsFixed(2)} kW',
              ),
              _KpiTile(
                icon: Icons.water_drop_rounded,
                iconColor: AppColors.linkBlue,
                iconBg: AppColors.iconContainerBg,
                label: 'المياه',
                valueLtr: report.totalWaterM3.toStringAsFixed(1),
                unitLtr: 'm³',
                footnote: report.hasWaterSensor
                    ? 'حساس التدفق'
                    : 'إدخال يدوي',
                onTap: () => _showManualWaterSheet(context, ref),
              ),
              _KpiTile(
                icon: Icons.cyclone_rounded,
                iconColor: AppColors.statusOkFg,
                iconBg: AppColors.statusOkBg,
                label: 'ساعات تشغيل البدال',
                valueLtr: report.totalAeratorHours.toStringAsFixed(1),
                unitLtr: 'س',
                footnote: 'من السبت للجمعة',
              ),
              _KpiTile(
                icon: Icons.notifications_active_outlined,
                iconColor: AppColors.statusDangerFg,
                iconBg: AppColors.statusDangerBg,
                label: 'عدد الإنذارات',
                valueLtr: '${report.totalAlerts}',
                unitLtr: 'إنذار',
                footnote: 'خلال الأسبوع',
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Electricity Pie Chart
          AppCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: AppColors.statusWarnFg,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'استهلاك الكهرباء اليومي (kWh)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'تعديل القدرة',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.linkBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'محسوبة من ساعات التشغيل × ${report.aeratorPowerKw.toStringAsFixed(2)} kW (غيّر قدرة البدال الحقيقية من الإعدادات)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                _DailyBreakdownPieSection(
                  values: report.days
                      .map((d) => d.electricityKwh(report.aeratorPowerKw))
                      .toList(),
                  dayNames: report.days.map((d) => d.dayNameAr).toList(),
                  colors: _dayColors,
                  unit: 'kWh',
                  total: report.totalElectricityKwh,
                  emptyMessage: 'لا توجد ساعات تشغيل مسجلة في هذا الأسبوع',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Water Pie Chart
          AppCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      size: 18,
                      color: AppColors.linkBlue,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'استهلاك المياه اليومي (m³)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showManualWaterSheet(context, ref),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('إدخال يدوي'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.linkBlue,
                        minimumSize: const Size(44, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const Text(
                  'ملاحظة: لا يوجد حساس مياه حالياً على ESP32 — أدخِل الكمية يدوياً أو اربط حساس تدفق مثل YF-S201 مستقبلاً.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                _DailyBreakdownPieSection(
                  values: report.days.map((d) => d.waterM3).toList(),
                  dayNames: report.days.map((d) => d.dayNameAr).toList(),
                  colors: _dayColors,
                  unit: 'm³',
                  total: report.totalWaterM3,
                  emptyMessage: 'لم يتم تسجيل كمية المياه لهذا الأسبوع بعد',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Sensor & DO Status Donut Charts
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'توزيع الحساسات والأكسجين',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  _MiniLegendDot(color: AppColors.statusOkFg, label: 'طبيعي'),
                  SizedBox(width: 8),
                  _MiniLegendDot(color: AppColors.statusWarnFg, label: 'عالي'),
                  SizedBox(width: 8),
                  _MiniLegendDot(color: AppColors.statusDangerFg, label: 'واطي'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            itemCount: report.distributions.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              return _MetricDonutCard(dist: report.distributions[index]);
            },
          ),
        ],
      ),
    );
  }

  void _showManualWaterSheet(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var selectedDay = report.days.lastWhere(
      (d) => !d.date.isAfter(today),
      orElse: () => report.days.first,
    ).date;

    final initialVal =
        pond.manualWaterByDay[WeeklyReportData.dayKey(selectedDay)] ?? 0.0;
    final ctrl = TextEditingController(
      text: initialVal > 0 ? initialVal.toStringAsFixed(1) : '',
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'إدخال كمية المياه يدوياً (m³)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اختر اليوم وأدخل كمية المياه المستخدمة بالمتر المكعب، أو اربط حساس تدفق (YF-S201) على ESP32 للقراءة التلقائية.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: report.days.map((d) {
                      final isSelected = d.date == selectedDay;
                      return ChoiceChip(
                        label: Text(d.dayNameAr),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) {
                          setSheetState(() {
                            selectedDay = d.date;
                            final existing = pond.manualWaterByDay[
                                    WeeklyReportData.dayKey(selectedDay)] ??
                                0.0;
                            ctrl.text = existing > 0
                                ? existing.toStringAsFixed(1)
                                : '';
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: ctrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'الكمية (m³)',
                      hintText: '5.0',
                    ),
                    validator: (v) {
                      final n = double.tryParse(v?.trim() ?? '');
                      if (n == null || n < 0 || n > 10000) {
                        return 'أدخل رقماً صحيحاً بالمتر المكعب';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final val = double.parse(ctrl.text.trim());
                      await ref.read(pondRepositoryProvider).setManualWaterUsage(
                            pond.pondId,
                            selectedDay,
                            val,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('حفظ كمية المياه'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(ctrl.dispose);
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.valueLtr,
    required this.unitLtr,
    required this.footnote,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String valueLtr;
  final String unitLtr;
  final String footnote;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '$valueLtr ',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextSpan(
                      text: unitLtr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            footnote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _DailyBreakdownPieSection extends StatelessWidget {
  const _DailyBreakdownPieSection({
    required this.values,
    required this.dayNames,
    required this.colors,
    required this.unit,
    required this.total,
    required this.emptyMessage,
  });

  final List<double> values;
  final List<String> dayNames;
  final List<Color> colors;
  final String unit;
  final double total;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }

    final sections = <PieChartSectionData>[];
    for (int i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final pct = (values[i] / total) * 100;
      sections.add(
        PieChartSectionData(
          value: values[i],
          color: colors[i],
          radius: 34,
          title: pct >= 10 ? '${pct.round()}%' : '',
          titleStyle: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 128,
          height: 128,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 28,
                  sectionsSpace: 2,
                  borderData: FlBorderData(show: false),
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      total.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: List.generate(values.length, (i) {
              final v = values[i];
              final pct = total > 0 ? (v / total) * 100 : 0.0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors[i],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        dayNames[i],
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${v.toStringAsFixed(1)} $unit (${pct.round()}%)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MiniLegendDot extends StatelessWidget {
  const _MiniLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _MetricDonutCard extends StatelessWidget {
  const _MetricDonutCard({required this.dist});

  final MetricDistribution dist;

  @override
  Widget build(BuildContext context) {
    final hasData =
        dist.normalPct + dist.highPct + dist.lowPct > 0;

    final sections = !hasData
        ? [
            PieChartSectionData(
              value: 1,
              color: AppColors.divider,
              radius: 12,
              showTitle: false,
            ),
          ]
        : [
            if (dist.normalPct > 0)
              PieChartSectionData(
                value: dist.normalPct,
                color: AppColors.statusOkFg,
                radius: 13,
                showTitle: false,
              ),
            if (dist.highPct > 0)
              PieChartSectionData(
                value: dist.highPct,
                color: AppColors.statusWarnFg,
                radius: 13,
                showTitle: false,
              ),
            if (dist.lowPct > 0)
              PieChartSectionData(
                value: dist.lowPct,
                color: AppColors.statusDangerFg,
                radius: 13,
                showTitle: false,
              ),
          ];

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            dist.labelAr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sections: sections,
                    centerSpaceRadius: 25,
                    sectionsSpace: 2,
                    borderData: FlBorderData(show: false),
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasData ? dist.formattedAverage : '—',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (dist.unit.isNotEmpty)
                        Text(
                          dist.unit,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _PctMiniTag(
                label: 'طبيعي',
                pct: dist.normalPct,
                color: AppColors.statusOkFg,
              ),
              _PctMiniTag(
                label: 'عالي',
                pct: dist.highPct,
                color: AppColors.statusWarnFg,
              ),
              _PctMiniTag(
                label: 'واطي',
                pct: dist.lowPct,
                color: AppColors.statusDangerFg,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PctMiniTag extends StatelessWidget {
  const _PctMiniTag({
    required this.label,
    required this.pct,
    required this.color,
  });

  final String label;
  final double pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '${pct.round()}%',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
