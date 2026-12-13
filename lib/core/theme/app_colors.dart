import 'package:flutter/material.dart';

/// Design tokens extracted directly from `design/*.html` (v6) and `AGENT_BRIEF.md`.
class AppColors {
  AppColors._();

  // Surfaces & backgrounds
  static const Color bodyBg = Color(0xFFF2F7FA);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color headerBg = Color(0xFF06233A);
  static const Color softBlueBg = Color(0xFFEEF7FB);
  static const Color iconContainerBg = Color(0xFFE2F2FB);
  static const Color pushPreviewBg = Color(0xFFF4F7FB);

  // Brand & accents
  static const Color primary = Color(0xFF89CFF0);
  static const Color onPrimary = Color(0xFF08324A);
  static const Color waveLineAccent = Color(0xFF90E4A6);
  static const Color linkBlue = Color(0xFF1B7FB8);

  // Text
  static const Color textPrimary = Color(0xFF0B2A3C);
  static const Color textMuted = Color(0xFF587285);
  static const Color textPlaceholder = Color(0xFF7F9CC2);
  static const Color headerTitle = Color(0xFFFFFFFF);
  static const Color headerSubtitle = Color(0xFFD6ECF7);

  // Status colors
  static const Color statusOkFg = Color(0xFF23854A);
  static const Color statusOkBg = Color(0xFFE2F7E9);
  static const Color statusWarnFg = Color(0xFFA35F00);
  static const Color statusWarnBg = Color(0xFFFFF1DA);
  static const Color statusWarnBorder = Color(0xFFF3D29A);
  static const Color statusWarnText = Color(0xFF7A4600);
  static const Color statusWarnDot = Color(0xFFFFC15E);
  static const Color statusDangerFg = Color(0xFFC2412F);
  static const Color statusDangerBg = Color(0xFFFDE5E1);

  // Dividers & borders
  static const Color divider = Color(0xFFDDEBF2);
  static const Color dividerSubtle = Color(0xFFE7F0F5);
  static const Color switchInactive = Color(0xFFC9D9E2);

  // Aerator ON special text/glow
  static const Color aeratorOnText = Color(0xFF0B2A1A);
  static const Color aeratorOnGlow = Color(0x738EDC6A); // rgba(142,220,106,0.45)

  // Shadows
  static const Color cardShadowColor = Color(0x2E042D4B); // rgba(4,45,75,0.18)
  static const Color navShadowColor = Color(0x4D042D4B); // rgba(4,45,75,0.30)

  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: cardShadowColor,
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get navShadow => const [
        BoxShadow(
          color: navShadowColor,
          blurRadius: 30,
          offset: Offset(0, 10),
        ),
      ];

  static List<Shadow> get headerTextShadow => const [
        Shadow(
          color: Color(0x73000000),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ];
}
