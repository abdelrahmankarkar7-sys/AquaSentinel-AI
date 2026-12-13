import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class _NavItemSpec {
  const _NavItemSpec({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

/// Floating white bottom navigation bar with active top indicator and unread alerts badge.
class FloatingBottomNav extends StatelessWidget {
  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadAlertsCount = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadAlertsCount;

  static const List<_NavItemSpec> _items = [
    _NavItemSpec(label: 'الرئيسية', icon: Icons.home_outlined),
    _NavItemSpec(label: 'الأكسجين', icon: Icons.bubble_chart_outlined),
    _NavItemSpec(label: 'البدال', icon: Icons.cyclone_rounded),
    _NavItemSpec(label: 'الإنذارات', icon: Icons.notifications_none_rounded),
    _NavItemSpec(label: 'التقرير', icon: Icons.pie_chart_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 14 + bottomInset),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppColors.navShadow,
        ),
        child: Row(
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final isActive = index == currentIndex;
            final color =
                isActive ? AppColors.statusOkFg : AppColors.textMuted;

            return Expanded(
              child: Semantics(
                button: true,
                selected: isActive,
                label: index == 3 && unreadAlertsCount > 0
                    ? '${item.label}، $unreadAlertsCount جديدة'
                    : item.label,
                child: InkWell(
                  onTap: () => onTap(index),
                  borderRadius: BorderRadius.circular(18),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 22,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: isActive
                                    ? AppColors.statusOkFg
                                    : Colors.transparent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Icon(item.icon, size: 22, color: color),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                        if (index == 3 && unreadAlertsCount > 0)
                          Positioned(
                            top: 4,
                            left: 14,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: AppColors.statusDangerFg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  unreadAlertsCount > 99
                                      ? '99+'
                                      : '$unreadAlertsCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
