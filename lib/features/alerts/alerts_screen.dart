import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/alert_model.dart';
import '../../data/models/pond_state.dart';
import '../../data/services/notification_service.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';

enum _AlertFilter { all, doOnly, sensorOnly }

/// Alerts & mobile push-notification preview screen (`الإنذارات`) matching `design/Alerts.html`.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  _AlertFilter _filter = _AlertFilter.all;

  @override
  Widget build(BuildContext context) {
    final pondAsync = ref.watch(pondStreamProvider);
    final unreadCount = pondAsync.valueOrNull?.unreadAlertsCount ?? 0;

    return Column(
      children: [
        if (widget.showHeader)
          WaveHeader(
            subtitle: unreadCount > 0
                ? '$unreadCount تنبيهات جديدة'
                : 'كل التنبيهات مقروءة',
            title: 'الإنذارات',
          ),
        Expanded(
          child: pondAsync.when(
            loading: () => const LoadingStateView(),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'تعذر تحميل الإنذارات',
                subtitle: err.toString(),
              ),
            ),
            data: (pond) => _buildBody(pond),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(PondState pond) {
    final filtered = pond.alerts.where((a) {
      return switch (_filter) {
        _AlertFilter.all => true,
        _AlertFilter.doOnly => a.type == AlertCategory.doAlert,
        _AlertFilter.sensorOnly => a.type == AlertCategory.sensor,
      };
    }).toList();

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'شكل الإشعار على الموبايل',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
              TextButton.icon(
                onPressed: () {
                  final do30 = pond.ai.do30Min.toStringAsFixed(1);
                  final aeratorNote = pond.aerator.state
                      ? 'البدال اشتغل تلقائياً.'
                      : 'يرجى فحص البدال.';
                  final playSound = ref
                      .read(notificationSettingsProvider)
                      .oxygenSoundEnabled;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'سيظهر إشعار حقيقي على شاشة الموبايل بعد 3 ثوانٍ',
                      ),
                    ),
                  );
                  Future<void>.delayed(const Duration(seconds: 3), () {
                    NotificationService.showSystemNotification(
                      title: '⚠ الأكسجين هيقل في ${pond.name}',
                      body: 'التوقع $do30 mg/L بعد 30 دقيقة. $aeratorNote',
                      playSound: playSound,
                    );
                  });
                },
                icon: const Icon(Icons.notifications_active_outlined, size: 16),
                label: const Text('تجربة إشعار على الشاشة'),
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
          const SizedBox(height: 4),
          _MobilePushPreviewCard(pond: pond),
          const SizedBox(height: 12),
          Row(
            children: [
              _FilterChipPill(
                label: 'الكل',
                selected: _filter == _AlertFilter.all,
                onTap: () => setState(() => _filter = _AlertFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'الأكسجين',
                selected: _filter == _AlertFilter.doOnly,
                onTap: () => setState(() => _filter = _AlertFilter.doOnly),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: 'الحساسات',
                selected: _filter == _AlertFilter.sensorOnly,
                onTap: () => setState(() => _filter = _AlertFilter.sensorOnly),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.notifications_off_outlined,
              title: 'لا توجد إنذارات في هذا التصنيف',
              subtitle: 'ستظهر التنبيهات الجديدة هنا فور صدورها',
            )
          else
            ..._buildGroupedList(filtered),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedList(List<AlertItem> alerts) {
    final now = DateTime.now();
    final widgets = <Widget>[];
    String? currentDay;

    for (final alert in alerts) {
      final dayLabel = AppFormatters.formatDayLabel(alert.ts, now: now);
      if (dayLabel != currentDay) {
        currentDay = dayLabel;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 6, bottom: 6),
            child: Text(
              dayLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
        );
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _AlertRowCard(alert: alert, dayLabel: dayLabel),
        ),
      );
    }

    return widgets;
  }
}

class _MobilePushPreviewCard extends StatelessWidget {
  const _MobilePushPreviewCard({required this.pond});

  final PondState pond;

  @override
  Widget build(BuildContext context) {
    final do30 = pond.ai.do30Min.toStringAsFixed(1);
    final aeratorNote =
        pond.aerator.state ? 'البدال اشتغل تلقائياً.' : 'يرجى فحص البدال.';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.pushPreviewBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x45000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/logo-icon.png',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 36,
                height: 36,
                color: AppColors.primary,
                child: const Icon(Icons.water_rounded, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        'AquaSentinel AI',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4A5C75),
                        ),
                      ),
                    ),
                    Text(
                      'الآن',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4A5C75),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '⚠ الأكسجين هيقل في ${pond.name}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1F3A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'التوقع $do30 mg/L بعد 30 دقيقة. $aeratorNote',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF33455E),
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

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.cardBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : Colors.white.withValues(alpha: 0.7),
            ),
            boxShadow: selected ? null : AppColors.cardShadow,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.onPrimary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertRowCard extends StatelessWidget {
  const _AlertRowCard({required this.alert, required this.dayLabel});

  final AlertItem alert;
  final String dayLabel;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, sym) = switch (alert.severity) {
      AlertSeverity.danger => (
          AppColors.statusDangerFg,
          AppColors.statusDangerBg,
          '!'
        ),
      AlertSeverity.warn => (
          AppColors.statusWarnFg,
          AppColors.statusWarnBg,
          '!'
        ),
      AlertSeverity.ok => (
          AppColors.statusOkFg,
          AppColors.statusOkBg,
          '✓'
        ),
    };

    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              sym,
              style: TextStyle(
                color: fg,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  alert.message,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                dayLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppFormatters.formatTimeAr12h(alert.ts),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
