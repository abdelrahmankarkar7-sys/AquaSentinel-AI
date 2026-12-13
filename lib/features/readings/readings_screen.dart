import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/sensor_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/pond_reading.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/thresholds_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';

enum ReadingsPeriod { lastHour, today, week }

final readingsPeriodProvider =
    StateProvider<ReadingsPeriod>((ref) => ReadingsPeriod.lastHour);

List<SensorReading> filterReadingsByPeriod(
  PondState pond,
  ReadingsPeriod period,
) {
  final now = DateTime.now();
  final cutoff = switch (period) {
    ReadingsPeriod.lastHour => now.subtract(const Duration(hours: 1)),
    ReadingsPeriod.today => DateTime(now.year, now.month, now.day),
    ReadingsPeriod.week => now.subtract(const Duration(days: 7)),
  };
  return pond.history.where((r) => !r.ts.isBefore(cutoff)).toList();
}

Future<void> exportReadingsCsv(
  BuildContext context,
  PondState pond,
  ReadingsPeriod period,
) async {
  try {
    final rows = filterReadingsByPeriod(pond, period);
    final buffer = StringBuffer()
      ..writeln('timestamp,temp_c,ph,tds_ppm,turbidity_ntu,do_mg_l');
    for (final r in rows) {
      buffer.writeln(
        '${r.ts.toIso8601String()},'
        '${r.temp.toStringAsFixed(1)},'
        '${r.ph.toStringAsFixed(1)},'
        '${r.tds.toStringAsFixed(0)},'
        '${r.turb.toStringAsFixed(0)},'
        '${(r.doNow ?? pond.ai.doNow).toStringAsFixed(1)}',
      );
    }

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/aquasentinel_readings_$stamp.csv');
    await file.writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      text: 'قراءات ${pond.name} — AquaSentinel AI',
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تعذر تصدير ملف CSV: $e'),
        backgroundColor: AppColors.statusDangerFg,
      ),
    );
  }
}

/// All readings table & CSV export screen (`كل القراءات`) matching `design/Readings.html`.
class ReadingsScreen extends ConsumerStatefulWidget {
  const ReadingsScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  ConsumerState<ReadingsScreen> createState() => _ReadingsScreenState();
}

class _ReadingsScreenState extends ConsumerState<ReadingsScreen> {
  bool _exporting = false;

  Future<void> _exportCsv(PondState pond, ReadingsPeriod period) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await exportReadingsCsv(context, pond, period);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pondAsync = ref.watch(pondStreamProvider);
    final period = ref.watch(readingsPeriodProvider);

    return Column(
      children: [
        if (widget.showHeader)
          WaveHeader(
            subtitle: pondAsync.valueOrNull?.name ?? 'حوض رقم 1',
            title: 'كل القراءات',
            actions: [
              HeaderActionButton(
                icon: Icons.download_rounded,
                semanticLabel: 'تصدير القراءات',
                solidWhite: true,
                onTap: () {
                  final pond = pondAsync.valueOrNull;
                  if (pond != null) _exportCsv(pond, period);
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
                title: 'تعذر تحميل القراءات',
                subtitle: err.toString(),
              ),
            ),
            data: (pond) => _buildBody(pond, period),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(PondState pond, ReadingsPeriod period) {
    final rows = filterReadingsByPeriod(pond, period);
    final t = pond.thresholds;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!pond.isDeviceOnline) ...[
            OfflineDeviceBanner(deviceId: pond.device.id),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              _MiniLatestTile(
                label: 'الحرارة',
                value: pond.live.temp.toStringAsFixed(1),
                unit: '°C',
                isWarn:
                    t.evaluateSensor(SensorType.temp, pond.live.temp) !=
                        ReadingStatus.ok,
              ),
              const SizedBox(width: 6),
              _MiniLatestTile(
                label: 'pH',
                value: pond.live.ph.toStringAsFixed(1),
                unit: 'درجة',
                isWarn: t.evaluateSensor(SensorType.ph, pond.live.ph) !=
                    ReadingStatus.ok,
              ),
              const SizedBox(width: 6),
              _MiniLatestTile(
                label: 'TDS',
                value: pond.live.tds.toStringAsFixed(0),
                unit: 'ppm',
                isWarn: t.evaluateSensor(SensorType.tds, pond.live.tds) !=
                    ReadingStatus.ok,
              ),
              const SizedBox(width: 6),
              _MiniLatestTile(
                label: 'العكارة',
                value: pond.live.turb.toStringAsFixed(0),
                unit: 'NTU',
                isWarn:
                    t.evaluateSensor(SensorType.turb, pond.live.turb) !=
                        ReadingStatus.ok,
              ),
              const SizedBox(width: 6),
              _MiniLatestTile(
                label: 'الأكسجين',
                value: pond.ai.doNow.toStringAsFixed(1),
                unit: 'mg/L',
                highlightBorder: true,
                isWarn: pond.ai.doNow < t.doDanger,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedToggle<ReadingsPeriod>(
            options: const [
              SegmentOption(
                value: ReadingsPeriod.lastHour,
                label: 'آخر ساعة',
              ),
              SegmentOption(value: ReadingsPeriod.today, label: 'اليوم'),
              SegmentOption(value: ReadingsPeriod.week, label: 'أسبوع'),
            ],
            selected: period,
            onChanged: (next) =>
                ref.read(readingsPeriodProvider.notifier).state = next,
            minHeight: 40,
            fontSize: 13,
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            const EmptyStateView(
              icon: Icons.table_rows_outlined,
              title: 'لا توجد قراءات في هذه الفترة',
              subtitle: 'اختر فترة زمنية أطول لعرض السجل',
            )
          else
            AppCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  _TableRowWidget.header(),
                  ...rows.take(30).map((r) => _TableRowWidget.data(r, t)),
                ],
              ),
            ),
          const SizedBox(height: 10),
          const Row(
            children: [
              CircleAvatar(
                radius: 4,
                backgroundColor: AppColors.statusWarnDot,
              ),
              SizedBox(width: 8),
              Text(
                'اللون البرتقالي = قراءة خارج المعدل الطبيعي',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLatestTile extends StatelessWidget {
  const _MiniLatestTile({
    required this.label,
    required this.value,
    required this.unit,
    this.isWarn = false,
    this.highlightBorder = false,
  });

  final String label;
  final String value;
  final String unit;
  final bool isWarn;
  final bool highlightBorder;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlightBorder
                ? AppColors.primary
                : Colors.white.withValues(alpha: 0.7),
            width: highlightBorder ? 1.5 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            const SizedBox(height: 2),
            Directionality(
              textDirection: TextDirection.ltr,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color:
                        isWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            Text(
              unit,
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableRowWidget extends StatelessWidget {
  const _TableRowWidget({
    required this.isHeader,
    required this.cells,
    required this.colors,
    required this.boldFlags,
  });

  final bool isHeader;
  final List<String> cells;
  final List<Color> colors;
  final List<bool> boldFlags;

  factory _TableRowWidget.header() {
    return const _TableRowWidget(
      isHeader: true,
      cells: [
        'الوقت',
        'الحرارة °C',
        'pH',
        'TDS ppm',
        'عكارة NTU',
        'DO mg/L',
      ],
      colors: [
        AppColors.textMuted,
        AppColors.textMuted,
        AppColors.textMuted,
        AppColors.textMuted,
        AppColors.textMuted,
        AppColors.textMuted,
      ],
      boldFlags: [false, false, false, false, false, false],
    );
  }

  factory _TableRowWidget.data(SensorReading r, Thresholds t) {
    final tempWarn = t.evaluateSensor(SensorType.temp, r.temp) != ReadingStatus.ok;
    final phWarn = t.evaluateSensor(SensorType.ph, r.ph) != ReadingStatus.ok;
    final tdsWarn = t.evaluateSensor(SensorType.tds, r.tds) != ReadingStatus.ok;
    final turbWarn = t.evaluateSensor(SensorType.turb, r.turb) != ReadingStatus.ok;
    final doVal = r.doNow ?? 6.0;
    final doWarn = doVal < 4.8;

    return _TableRowWidget(
      isHeader: false,
      cells: [
        AppFormatters.formatTimeHm(r.ts),
        r.temp.toStringAsFixed(1),
        r.ph.toStringAsFixed(1),
        r.tds.toStringAsFixed(0),
        r.turb.toStringAsFixed(0),
        doVal.toStringAsFixed(1),
      ],
      colors: [
        AppColors.textMuted,
        tempWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
        phWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
        tdsWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
        turbWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
        doWarn ? AppColors.statusWarnFg : AppColors.textPrimary,
      ],
      boldFlags: [false, tempWarn, phWarn, tdsWarn, turbWarn, doWarn],
    );
  }

  @override
  Widget build(BuildContext context) {
    const flexes = [105, 100, 80, 100, 90, 90];

    return Container(
      constraints: BoxConstraints(minHeight: isHeader ? 40 : 36),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isHeader ? AppColors.divider : AppColors.dividerSubtle,
          ),
        ),
      ),
      child: Row(
        children: List.generate(cells.length, (i) {
          final text = Text(
            cells[i],
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isHeader ? 11 : 12,
              fontWeight: boldFlags[i] ? FontWeight.w600 : FontWeight.w400,
              color: colors[i],
            ),
          );
          return Expanded(
            flex: flexes[i],
            child: isHeader
                ? text
                : Directionality(textDirection: TextDirection.ltr, child: text),
          );
        }),
      ),
    );
  }
}
