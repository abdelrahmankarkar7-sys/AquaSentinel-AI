import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/alert_model.dart';
import '../../data/models/pond_state.dart';
import '../../data/services/notification_service.dart';
import '../../providers/app_providers.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/wave_header.dart';
import '../aerator/aerator_screen.dart';
import '../alerts/alerts_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../oxygen/oxygen_screen.dart';
import '../settings/settings_screen.dart';
import '../weekly_report/weekly_report_screen.dart';

/// Main tab shell hosting the 5 primary screens with horizontal swipe (`PageView`),
/// synchronized shared `WaveHeader` (with page indicator dots), and `FloatingBottomNav`.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  late final PageController _pageController;
  bool _syncingFromSwipe = false;
  final Set<String> _seenAlertIds = <String>{};
  bool _seededInitialAlerts = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: ref.read(bottomNavIndexProvider),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index, PondState? pond) {
    _syncingFromSwipe = true;
    ref.read(bottomNavIndexProvider.notifier).state = index;
    _syncingFromSwipe = false;

    if (index == 3 && pond != null && pond.unreadAlertsCount > 0) {
      ref.read(pondRepositoryProvider).markAllAlertsRead(pond.pondId);
    }
  }

  void _jumpToPage(int index) {
    ref.read(bottomNavIndexProvider.notifier).state = index;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(bottomNavIndexProvider);
    final pond = ref.watch(pondStreamProvider).valueOrNull;
    final user = ref.watch(currentUserProvider).valueOrNull ??
        ref.watch(authRepositoryProvider).currentUser;
    final unreadCount = pond?.unreadAlertsCount ?? 0;

    ref.listen<AsyncValue<PondState>>(pondStreamProvider, (prev, next) {
      final state = next.valueOrNull;
      if (state == null) return;

      if (!_seededInitialAlerts) {
        _seenAlertIds.addAll(state.alerts.map((a) => a.id));
        _seededInitialAlerts = true;
        return;
      }

      final notifSettings = ref.read(notificationSettingsProvider);
      for (final alert in state.alerts) {
        if (_seenAlertIds.add(alert.id) && notifSettings.pushEnabled) {
          final playSound = alert.severity == AlertSeverity.danger
              ? notifSettings.oxygenSoundEnabled
              : true;
          NotificationService.showAlert(alert, playSound: playSound);
        }
      }
    });

    ref.listen<int>(bottomNavIndexProvider, (prev, next) {
      if (!_syncingFromSwipe && _pageController.hasClients) {
        final currentPage = _pageController.page?.round();
        if (currentPage != next) {
          _pageController.animateToPage(
            next,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      }
      if (next == 3 && pond != null && pond.unreadAlertsCount > 0) {
        ref.read(pondRepositoryProvider).markAllAlertsRead(pond.pondId);
      }
    });

    final (subtitle, title, actions) = _headerMetaForIndex(
      context,
      index: currentIndex,
      pond: pond,
      userName: user?.name,
      farmName: user?.farmName,
      unreadCount: unreadCount,
    );

    return Scaffold(
      backgroundColor: AppColors.bodyBg,
      body: Column(
        children: [
          WaveHeader(
            subtitle: subtitle,
            title: title,
            actions: actions,
            pageCount: 5,
            currentPage: currentIndex,
            onPageDotTap: _jumpToPage,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (idx) => _onPageChanged(idx, pond),
              children: const [
                _KeepAlivePage(child: DashboardScreen(showHeader: false)),
                _KeepAlivePage(child: OxygenScreen(showHeader: false)),
                _KeepAlivePage(child: AeratorScreen(showHeader: false)),
                _KeepAlivePage(child: AlertsScreen(showHeader: false)),
                _KeepAlivePage(child: WeeklyReportScreen(showHeader: false)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: currentIndex,
        unreadAlertsCount: unreadCount,
        onTap: _jumpToPage,
      ),
    );
  }

  (String, String, List<Widget>) _headerMetaForIndex(
    BuildContext context, {
    required int index,
    required PondState? pond,
    required String? userName,
    required String? farmName,
    required int unreadCount,
  }) {
    final pondName = pond?.name ?? 'حوض رقم 1';
    final hasName = userName != null && userName.isNotEmpty;
    final hasFarm = farmName != null && farmName.isNotEmpty;
    final greeting = hasName
        ? (hasFarm ? 'أهلاً $userName · $farmName' : 'أهلاً $userName')
        : 'أهلاً بيك';

    final bellButton = HeaderActionButton(
      icon: Icons.notifications_none_rounded,
      semanticLabel:
          unreadCount > 0 ? 'الإنذارات، $unreadCount جديدة' : 'الإنذارات',
      showUnreadDot: unreadCount > 0,
      onTap: () => _jumpToPage(3),
    );

    return switch (index) {
      0 => (
          greeting,
          pondName,
          [
            bellButton,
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
      1 => ('Dissolved Oxygen · DO', 'نسبة الأكسجين', [bellButton]),
      2 => ('جهاز التهوية · $pondName', 'البدال', [bellButton]),
      3 => (
          unreadCount > 0 ? '$unreadCount تنبيهات جديدة' : 'كل التنبيهات مقروءة',
          'الإنذارات',
          const <Widget>[],
        ),
      _ => (
          pondName,
          'التقرير الأسبوعي',
          [
            HeaderActionButton(
              icon: Icons.download_rounded,
              semanticLabel: 'تصدير التقرير',
              solidWhite: true,
              onTap: () {
                if (pond != null) {
                  final offset = ref.read(weeklyReportOffsetProvider);
                  final report = ref
                      .read(pondRepositoryProvider)
                      .buildWeeklyReport(pond, weekOffset: offset);
                  exportWeeklyReportCsv(context, pond, report);
                }
              },
            ),
          ],
        ),
    };
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
