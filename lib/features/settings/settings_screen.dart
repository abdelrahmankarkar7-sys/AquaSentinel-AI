import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/sensor_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/pond_state.dart';
import '../../data/models/thresholds_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/state_views.dart';
import '../../widgets/wave_header.dart';
import '../auth/login_screen.dart';

/// Settings screen (`الإعدادات`) matching `design/Settings.html`.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pondAsync = ref.watch(pondStreamProvider);
    final user = ref.watch(currentUserProvider).valueOrNull ??
        ref.watch(authRepositoryProvider).currentUser;
    final notif = ref.watch(notificationSettingsProvider);

    return Scaffold(
      backgroundColor: AppColors.bodyBg,
      body: Column(
        children: [
          const WaveHeader(
            showBackButton: true,
            subtitle: 'الحساب والجهاز والحدود',
            title: 'الإعدادات',
          ),
          Expanded(
            child: pondAsync.when(
              loading: () => const LoadingStateView(),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'تعذر تحميل الإعدادات',
                  subtitle: err.toString(),
                ),
              ),
              data: (pond) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onTap: () => _showAccountSheet(
                        context,
                        ref,
                        name: user?.name ?? 'مزارع',
                        farmName: user?.farmName ?? 'مزرعتي',
                        email: user?.email ?? 'example@mail.com',
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.iconContainerBg,
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 22,
                              color: AppColors.linkBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (user?.name.isNotEmpty ?? false)
                                      ? user!.name
                                      : 'حسابي',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${user?.farmName ?? 'مزرعتي'} · ${user?.email ?? 'example@mail.com'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: pond.isDeviceOnline
                                      ? AppColors.statusOkBg
                                      : AppColors.statusDangerBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.memory_rounded,
                                  size: 20,
                                  color: pond.isDeviceOnline
                                      ? AppColors.statusOkFg
                                      : AppColors.statusDangerFg,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'جهاز ${pond.device.id} · ${pond.name}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          pond.isDeviceOnline
                                              ? Icons.wifi_rounded
                                              : Icons.wifi_off_rounded,
                                          size: 14,
                                          color: pond.isDeviceOnline
                                              ? AppColors.statusOkFg
                                              : AppColors.statusDangerFg,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            pond.isDeviceOnline
                                                ? 'متصل · آخر مزامنة ${AppFormatters.formatLastSeenAgo(pond.device.lastSeen)}'
                                                : 'الجهاز غير متصل · آخر مزامنة ${AppFormatters.formatLastSeenAgo(pond.device.lastSeen)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _DashedActionButton(
                            label: '+ ربط جهاز جديد',
                            onTap: () => _showPairDeviceSheet(context, ref, pond),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'المعدل الطبيعي لكل حساس',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AppCard(
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          _ThresholdRow(
                            icon: SensorCatalog.temp.icon,
                            label: 'درجة الحرارة',
                            valueLtr: pond.thresholds
                                .normalRangeSettingLtr(SensorType.temp),
                            onTap: () => _editRangeThreshold(
                              context,
                              ref,
                              pond: pond,
                              title: 'تعديل مدى درجة الحرارة (°C)',
                              initialMin: pond.thresholds.tempMin,
                              initialMax: pond.thresholds.tempMax,
                              minBound: 10,
                              maxBound: 40,
                              step: 0.5,
                              decimals: 1,
                              onSave: (minVal, maxVal) =>
                                  pond.thresholds.copyWith(
                                tempMin: minVal,
                                tempMax: maxVal,
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _ThresholdRow(
                            icon: SensorCatalog.ph.icon,
                            label: 'درجة الحموضة pH',
                            valueLtr: pond.thresholds
                                .normalRangeSettingLtr(SensorType.ph),
                            onTap: () => _editRangeThreshold(
                              context,
                              ref,
                              pond: pond,
                              title: 'تعديل مدى درجة الحموضة (pH)',
                              initialMin: pond.thresholds.phMin,
                              initialMax: pond.thresholds.phMax,
                              minBound: 4.0,
                              maxBound: 10.0,
                              step: 0.1,
                              decimals: 1,
                              onSave: (minVal, maxVal) =>
                                  pond.thresholds.copyWith(
                                phMin: minVal,
                                phMax: maxVal,
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _ThresholdRow(
                            icon: SensorCatalog.tds.icon,
                            label: 'الأملاح TDS',
                            valueLtr: pond.thresholds
                                .normalRangeSettingLtr(SensorType.tds),
                            onTap: () => _editSingleMaxThreshold(
                              context,
                              ref,
                              pond: pond,
                              title: 'الحد الأقصى للأملاح TDS (ppm)',
                              label: 'أقصى قيمة طبيعية',
                              initialValue: pond.thresholds.tdsMax,
                              minBound: 100,
                              maxBound: 1500,
                              decimals: 0,
                              onSave: (v) =>
                                  pond.thresholds.copyWith(tdsMax: v),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _ThresholdRow(
                            icon: SensorCatalog.turb.icon,
                            label: 'العكارة',
                            valueLtr: pond.thresholds
                                .normalRangeSettingLtr(SensorType.turb),
                            onTap: () => _editSingleMaxThreshold(
                              context,
                              ref,
                              pond: pond,
                              title: 'الحد الأقصى للعكارة (NTU)',
                              label: 'أقصى قيمة طبيعية',
                              initialValue: pond.thresholds.turbMax,
                              minBound: 5,
                              maxBound: 200,
                              decimals: 0,
                              onSave: (v) =>
                                  pond.thresholds.copyWith(turbMax: v),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _ThresholdRow(
                            icon: Icons.bubble_chart_outlined,
                            label: 'الأكسجين: إنذار الخطر',
                            valueLtr: pond.thresholds.doDangerSettingLtr,
                            onTap: () => _editSingleMaxThreshold(
                              context,
                              ref,
                              pond: pond,
                              title: 'مستوى خطر الأكسجين (mg/L)',
                              label: 'إنذار خطر لما يقل عن',
                              initialValue: pond.thresholds.doDanger,
                              minBound: 2.0,
                              maxBound: 6.0,
                              decimals: 1,
                              onSave: (v) =>
                                  pond.thresholds.copyWith(doDanger: v),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _ThresholdRow(
                            icon: Icons.bolt_rounded,
                            label: 'قدرة البدال',
                            valueLtr:
                                '${pond.aeratorPowerKw.toStringAsFixed(2)} kW',
                            onTap: () => _editAeratorPowerSheet(
                              context,
                              ref,
                              pond: pond,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'الإشعارات',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AppCard(
                      radius: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          _SwitchRow(
                            title: 'إشعارات الموبايل',
                            subtitle: 'لكل قراءة خارج الطبيعي',
                            value: notif.pushEnabled,
                            onChanged: () => ref
                                .read(notificationSettingsProvider.notifier)
                                .togglePush(),
                          ),
                          _SwitchRow(
                            title: 'صوت إنذار الأكسجين',
                            subtitle: 'لما الأكسجين يقرّب من الخطر',
                            value: notif.oxygenSoundEnabled,
                            onChanged: () => ref
                                .read(notificationSettingsProvider.notifier)
                                .toggleOxygenSound(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color: AppColors.statusDangerBg,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () async {
                          await ref.read(authRepositoryProvider).signOut();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (_) => false,
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: const SizedBox(
                          height: 48,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                size: 18,
                                color: AppColors.statusDangerFg,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'تسجيل الخروج',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.statusDangerFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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

  void _showAccountSheet(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required String farmName,
    required String email,
  }) {
    final nameCtrl = TextEditingController(text: name);
    final farmCtrl = TextEditingController(text: farmName);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
                'بيانات الحساب',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم المزارع',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? 'برجاء إدخال اسم المزارع'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: farmCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم المزرعة',
                  prefixIcon: Icon(Icons.water_rounded),
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? 'برجاء إدخال اسم المزرعة'
                    : null,
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mail_outline_rounded),
                title: const Text('البريد الإلكتروني'),
                subtitle: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(email),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  await ref.read(authRepositoryProvider).updateProfile(
                        name: nameCtrl.text,
                        farmName: farmCtrl.text,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم تحديث بيانات الحساب')),
                    );
                  }
                },
                child: const Text('حفظ التعديلات'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      farmCtrl.dispose();
    });
  }

  void _showPairDeviceSheet(
    BuildContext context,
    WidgetRef ref,
    PondState pond,
  ) {
    final ctrl = TextEditingController(text: pond.device.id);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
                'ربط جهاز ESP32 جديد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'أدخل معرف الجهاز المطبوع على وحدة ESP32 الخاصة بالحوض.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: ctrl,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'معرف الجهاز (Device ID)',
                  hintText: 'ESP32-01',
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? 'برجاء إدخال معرف الجهاز'
                    : null,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  await ref
                      .read(pondRepositoryProvider)
                      .pairDevice(pond.pondId, ctrl.text.trim());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم ربط الجهاز ${ctrl.text.trim()} بنجاح'),
                      ),
                    );
                  }
                },
                child: const Text('حفظ وربط'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _editRangeThreshold(
    BuildContext context,
    WidgetRef ref, {
    required PondState pond,
    required String title,
    required double initialMin,
    required double initialMax,
    required double minBound,
    required double maxBound,
    required double step,
    required int decimals,
    required Thresholds Function(double minVal, double maxVal) onSave,
  }) {
    final minCtrl =
        TextEditingController(text: initialMin.toStringAsFixed(decimals));
    final maxCtrl =
        TextEditingController(text: initialMax.toStringAsFixed(decimals));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
              Text(
                title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: minCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: 'الحد الأدنى'),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n < minBound || n >= maxBound) {
                          return 'قيمة غير صالحة';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: maxCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: 'الحد الأقصى'),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        final minN = double.tryParse(minCtrl.text) ?? minBound;
                        if (n == null || n <= minN || n > maxBound) {
                          return 'يجب أن يكون أكبر من الأدنى';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final nextMin = double.parse(minCtrl.text);
                  final nextMax = double.parse(maxCtrl.text);
                  await ref
                      .read(pondRepositoryProvider)
                      .updateThresholds(pond.pondId, onSave(nextMin, nextMax));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('حفظ التعديلات'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      minCtrl.dispose();
      maxCtrl.dispose();
    });
  }

  void _editSingleMaxThreshold(
    BuildContext context,
    WidgetRef ref, {
    required PondState pond,
    required String title,
    required String label,
    required double initialValue,
    required double minBound,
    required double maxBound,
    required int decimals,
    required Thresholds Function(double value) onSave,
  }) {
    final ctrl =
        TextEditingController(text: initialValue.toStringAsFixed(decimals));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
              Text(
                title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: ctrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: label),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  if (n == null || n < minBound || n > maxBound) {
                    return 'أدخل رقماً بين $minBound و $maxBound';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final next = double.parse(ctrl.text);
                  await ref
                      .read(pondRepositoryProvider)
                      .updateThresholds(pond.pondId, onSave(next));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('حفظ التعديلات'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _editAeratorPowerSheet(
    BuildContext context,
    WidgetRef ref, {
    required PondState pond,
  }) {
    final ctrl =
        TextEditingController(text: pond.aeratorPowerKw.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
                'قدرة البدال (كيلووات)',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'أدخل قدرة البدال الحقيقية بالـ kW (القيمة المبدئية 0.75 kW) لحساب استهلاك الكهرباء في التقرير الأسبوعي.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: ctrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'القدرة (kW)',
                  hintText: '0.75',
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n < 0.05 || n > 50.0) {
                    return 'أدخل رقماً بين 0.05 و 50 kW';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final next = double.parse(ctrl.text.trim());
                  await ref
                      .read(pondRepositoryProvider)
                      .updateAeratorPowerKw(pond.pondId, next);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('حفظ القدرة'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }
}

class _DashedActionButton extends StatelessWidget {
  const _DashedActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.linkBlue, width: 1.2),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.linkBlue,
          ),
        ),
      ),
    );
  }
}

class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({
    required this.icon,
    required this.label,
    required this.valueLtr,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String valueLtr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.linkBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                valueLtr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.statusOkFg,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_left_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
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
          Semantics(
            toggled: value,
            label: title,
            child: InkWell(
              onTap: onChanged,
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                width: 58,
                height: 44,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 52,
                    height: 30,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: value
                          ? AppColors.statusOkFg
                          : AppColors.switchInactive,
                    ),
                    alignment: value
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFEFEFE),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
