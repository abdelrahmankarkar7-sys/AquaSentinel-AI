import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Builds the exact cubic-bezier wave path from `design/*.html` (`viewBox="0 0 390 30"`).
Path _buildWaveCurve(Size size) {
  final sx = size.width / 390.0;
  final sy = size.height / 30.0;
  return Path()
    ..moveTo(0, 14 * sy)
    ..cubicTo(60 * sx, 30 * sy, 120 * sx, 30 * sy, 195 * sx, 16 * sy)
    ..cubicTo(270 * sx, 2 * sy, 330 * sx, 0, 390 * sx, 14 * sy);
}

class _WaveEdgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final curve = _buildWaveCurve(size);
    final fillPath = Path.from(curve)
      ..lineTo(size.width, size.height + 1)
      ..lineTo(0, size.height + 1)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = AppColors.bodyBg
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      curve,
      Paint()
        ..color = AppColors.waveLineAccent.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HeaderActionButton extends StatelessWidget {
  const HeaderActionButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.showUnreadDot = false,
    this.solidWhite = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool showUnreadDot;
  final bool solidWhite;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: solidWhite
            ? AppColors.cardBg
            : Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        elevation: solidWhite ? 4 : 0,
        shadowColor: AppColors.cardShadowColor,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: solidWhite
                    ? Colors.white.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.35),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: solidWhite ? AppColors.textPrimary : Colors.white,
                ),
                if (showUnreadDot)
                  Positioned(
                    top: 8,
                    left: 9,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.statusDangerFg,
                        border: Border.all(
                          color: AppColors.headerBg,
                          width: 2,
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
  }
}

/// Sea-waves top header ending in the signature wave edge with light-green accent line.
class WaveHeader extends StatelessWidget {
  const WaveHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBackButton = false,
    this.onBack,
    this.actions = const [],
    this.pageCount,
    this.currentPage,
    this.onPageDotTap,
  });

  final String title;
  final String subtitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final int? pageCount;
  final int? currentPage;
  final ValueChanged<int>? onPageDotTap;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final showDots =
        pageCount != null && pageCount! > 1 && currentPage != null;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: AppColors.headerBg,
            child: Image.asset(
              'assets/sea-waves.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0A3A5C), AppColors.headerBg],
                  ),
                ),
              ),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                topPad + 16,
                20,
                showDots ? 4 : 6,
              ),
              child: Row(
                children: [
                  if (showBackButton)
                    HeaderActionButton(
                      icon: Icons.chevron_right_rounded,
                      semanticLabel: 'رجوع',
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                    )
                  else
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x4D000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/logo-icon.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.primary,
                            child: const Icon(
                              Icons.water_rounded,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: [
                            ...previousChildren,
                            if (currentChild != null) currentChild,
                          ],
                        );
                      },
                      child: Column(
                        key: ValueKey('$subtitle|$title'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.headerSubtitle,
                              shadows: AppColors.headerTextShadow,
                            ),
                          ),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: AppColors.headerTitle,
                              shadows: AppColors.headerTextShadow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          actions[i],
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (showDots)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Semantics(
                  label: 'صفحة ${currentPage! + 1} من $pageCount',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pageCount!, (index) {
                      final isActive = index == currentPage;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onPageDotTap == null
                            ? null
                            : () => onPageDotTap!(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 4,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            width: isActive ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: isActive
                                  ? AppColors.waveLineAccent
                                  : Colors.white.withValues(alpha: 0.42),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 30,
              child: CustomPaint(
                painter: _WaveEdgePainter(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Auth header variant used on [LoginScreen] with centered `logo-badge.png`.
class AuthWaveHeader extends StatelessWidget {
  const AuthWaveHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: AppColors.headerBg,
            child: Image.asset(
              'assets/sea-waves.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0A3A5C), AppColors.headerBg],
                  ),
                ),
              ),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, topPad + 16, 24, 4),
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x73001E32),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/logo-badge.png',
                      width: 132,
                      height: 132,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.water_drop_rounded,
                        size: 96,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headerTitle,
                      shadows: AppColors.headerTextShadow,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.headerSubtitle,
                      shadows: AppColors.headerTextShadow,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 30,
              child: CustomPaint(
                painter: _WaveEdgePainter(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
