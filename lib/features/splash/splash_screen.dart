import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../auth/login_screen.dart';
import '../shell/main_shell_screen.dart';

/// Full-sea welcome screen matching `design/Splash.html`.
///
/// Automatically routes returning signed-in users straight to [MainShellScreen]
/// without asking them to log in again.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    final existingUser = ref.read(authRepositoryProvider).currentUser;
    if (existingUser != null) {
      Future<void>.delayed(const Duration(milliseconds: 900), _goHomeIfMounted);
    }
  }

  void _goHomeIfMounted() {
    if (!mounted || _navigated) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShellScreen()),
    );
  }

  void _goLogin() {
    if (!mounted || _navigated) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final badgeSize = (screenWidth - 48).clamp(220.0, 340.0);
    final existingUser = ref.watch(authRepositoryProvider).currentUser;

    return Scaffold(
      backgroundColor: AppColors.headerBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/sea-waves.jpg',
            fit: BoxFit.cover,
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
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x73001E32),
                                blurRadius: 24,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/logo-badge.png',
                            width: badgeSize,
                            height: badgeSize,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.water_drop_rounded,
                              size: 160,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: Text(
                            existingUser != null
                                ? 'أهلاً بيك يا ${existingUser.name} · ${existingUser.farmName}'
                                : 'نظام ذكي لمراقبة جودة المياه وتوقّع الأكسجين في المزارع السمكية',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.7,
                              color: Colors.white,
                              shadows: AppColors.headerTextShadow,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              existingUser != null ? _goHomeIfMounted : _goLogin,
                          child: Text(existingUser != null ? 'متابعة' : 'ابدأ'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'ESP32 · Machine Learning · Real-time',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.headerSubtitle,
                            shadows: AppColors.headerTextShadow,
                          ),
                        ),
                      ),
                    ],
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
