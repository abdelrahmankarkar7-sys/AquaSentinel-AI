import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/aerator_state.dart';
import '../../data/models/pond_state.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';

/// Aerator control screen (`البدال`) matching `design/Aerator.html`.
class AeratorScreen extends ConsumerWidget {
  const AeratorScreen({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pondAsync = ref.watch(pondStreamProvider);

    return Column(
      children: [
        if (showHeader)
          WaveHeader(
            subtitle:
                'جهاز التهوية · ${pondAsync.valueOrNull?.name ?? 'حوض رقم 1'}',
            title: 'البدال',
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
                title: 'تعذر تحميل حالة البدال',
                subtitle: err.toString(),
              ),
            ),
            data: (pond) => _AeratorBody(pond: pond),
          ),
        ),
      ],
    );
  }
}

class _AeratorBody extends ConsumerWidget {
  const _AeratorBody({required this.pond});

  final PondState pond;

  double _round1(double v) => double.parse(v.toStringAsFixed(1));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aerator = pond.aerator;
    final repo = ref.read(pondRepositoryProvider);
    final isAuto = aerator.isAuto;
    final isOn = aerator.state;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!pond.isDeviceOnline) ...[
            OfflineDeviceBanner(deviceId: pond.device.id),
            const SizedBox(height: 10),
          ],
          SegmentedToggle<AeratorMode>(
            options: const [
              SegmentOption(value: AeratorMode.auto, label: 'تلقائي'),
              SegmentOption(value: AeratorMode.manual, label: 'يدوي'),
            ],
            selected: aerator.mode,
            onChanged: (mode) => repo.setAeratorMode(pond.pondId, mode),
            minHeight: 46,
            fontSize: 15,
          ),
          const SizedBox(height: 18),
          Center(
            child: _BigPowerButton(
              isOn: isOn,
              disabled: isAuto,
              onTap: isAuto
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'حوّل إلى الوضع اليدوي للتحكم المباشر في البدال',
                          ),
                        ),
                      );
                    }
                  : () => repo.setManualAeratorPower(pond.pondId, !isOn),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isAuto
                ? 'الوضع التلقائي: النظام بيشغّل البدال لوحده لما الأكسجين يقل'
                : 'الوضع اليدوي: دوس على الزرار علشان تشغّل أو توقف البدال',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.6,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _StepperRow(
                  title: 'يشتغل لما الأكسجين يقل عن',
                  subtitle: 'حسب توقع النموذج',
                  valueText: aerator.startBelow.toStringAsFixed(1),
                  onDecrease: aerator.startBelow > 3.0
                      ? () => repo.updateAeratorThresholds(
                            pond.pondId,
                            startBelow: _round1(
                              (aerator.startBelow - 0.1).clamp(3.0, 7.8),
                            ),
                            stopAt: aerator.stopAt,
                          )
                      : null,
                  onIncrease: aerator.startBelow < aerator.stopAt - 0.2
                      ? () => repo.updateAeratorThresholds(
                            pond.pondId,
                            startBelow: _round1(
                              (aerator.startBelow + 0.1)
                                  .clamp(3.0, aerator.stopAt - 0.2),
                            ),
                            stopAt: aerator.stopAt,
                          )
                      : null,
                ),
                const Divider(height: 1, color: AppColors.divider),
                _StepperRow(
                  title: 'يقف لما الأكسجين يوصل',
                  subtitle: 'بعد ما يرجع طبيعي',
                  valueText: aerator.stopAt.toStringAsFixed(1),
                  onDecrease: aerator.stopAt > aerator.startBelow + 0.2
                      ? () => repo.updateAeratorThresholds(
                            pond.pondId,
                            startBelow: aerator.startBelow,
                            stopAt: _round1(
                              (aerator.stopAt - 0.1)
                                  .clamp(aerator.startBelow + 0.2, 8.0),
                            ),
                          )
                      : null,
                  onIncrease: aerator.stopAt < 8.0
                      ? () => repo.updateAeratorThresholds(
                            pond.pondId,
                            startBelow: aerator.startBelow,
                            stopAt: _round1(
                              (aerator.stopAt + 0.1).clamp(3.2, 8.0),
                            ),
                          )
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'سجل اليوم',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      AppFormatters.formatDurationShort(
                        aerator.todayRunDuration,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (aerator.log.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'لا توجد أحداث تشغيل اليوم حتى الآن',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  )
                else
                  ...aerator.log.take(6).map(
                        (entry) => SizedBox(
                          height: 40,
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: entry.on
                                      ? AppColors.statusOkFg
                                      : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  entry.descriptionAr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  AppFormatters.formatTimeHm(entry.ts),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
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

class _BigPowerButton extends StatelessWidget {
  const _BigPowerButton({
    required this.isOn,
    required this.disabled,
    required this.onTap,
  });

  final bool isOn;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = isOn ? AppColors.statusOkFg : AppColors.cardBg;
    final fgColor = isOn ? AppColors.aeratorOnText : AppColors.textMuted;

    return Semantics(
      button: true,
      toggled: isOn,
      enabled: !disabled,
      label: 'تشغيل أو إيقاف البدال',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 156,
          height: 156,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.35),
            border: Border.all(
              color: isOn ? Colors.white : AppColors.divider,
              width: 2,
            ),
            boxShadow: isOn
                ? const [
                    BoxShadow(
                      color: AppColors.aeratorOnGlow,
                      blurRadius: 40,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.power_settings_new_rounded,
                  size: 36,
                  color: fgColor,
                ),
                const SizedBox(height: 4),
                Text(
                  isOn ? 'شغّال' : 'متوقف',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.title,
    required this.subtitle,
    required this.valueText,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String title;
  final String subtitle;
  final String valueText;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepButton(
                  symbol: '−',
                  semanticLabel: 'تقليل',
                  onTap: onDecrease,
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 36,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      valueText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _StepButton(
                  symbol: '+',
                  semanticLabel: 'زيادة',
                  onTap: onIncrease,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.symbol,
    required this.semanticLabel,
    required this.onTap,
  });

  final String symbol;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.softBlueBg,
        borderRadius: BorderRadius.circular(12),
        elevation: 2,
        shadowColor: AppColors.cardShadowColor,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
            ),
            child: Text(
              symbol,
              style: TextStyle(
                fontSize: 20,
                color: onTap == null
                    ? AppColors.textMuted.withValues(alpha: 0.4)
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
