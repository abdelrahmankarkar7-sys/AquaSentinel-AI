import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/wave_header.dart';
import '../shell/main_shell_screen.dart';

/// Login & Registration screen matching `design/Login.html`.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _farmCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _farmCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'برجاء إدخال البريد الإلكتروني أو رقم الموبايل';
    }
    final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
    final isPhone = RegExp(r'^\+?[0-9]{10,15}$').hasMatch(v);
    if (!isEmail && !isPhone) {
      return 'برجاء إدخال بريد إلكتروني أو رقم موبايل صحيح';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'برجاء إدخال كلمة المرور';
    }
    if (_isRegister && v.length < 8) {
      return 'كلمة المرور يجب أن تكون 8 حروف على الأقل';
    }
    if (v.length < 6) {
      return 'كلمة المرور قصيرة جداً';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    try {
      final auth = ref.read(authRepositoryProvider);
      if (_isRegister) {
        await auth.register(
          name: _nameCtrl.text,
          farmName: _farmCtrl.text,
          identifier: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      } else {
        await auth.signIn(
          identifier: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }

      if (!mounted) return;
      ref.read(bottomNavIndexProvider.notifier).state = 0;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShellScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusDangerFg,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _demoQuickSignIn() async {
    setState(() => _isSubmitting = true);
    try {
      await ref.read(authRepositoryProvider).signIn(
            identifier: 'example@mail.com',
            password: '123456',
          );
      if (!mounted) return;
      ref.read(bottomNavIndexProvider.notifier).state = 0;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShellScreen()),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final formKey = GlobalKey<FormState>();

    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة كلمة المرور'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: resetCtrl,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              hintText: 'example@mail.com',
            ),
            validator: (v) {
              final text = v?.trim() ?? '';
              if (text.isEmpty || !text.contains('@')) {
                return 'برجاء إدخال بريد إلكتروني صحيح';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              await ref
                  .read(authRepositoryProvider)
                  .sendPasswordReset(resetCtrl.text.trim());
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('إرسال'),
          ),
        ],
      ),
    );

    resetCtrl.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال رابط استعادة كلمة المرور على بريدك الإلكتروني'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bodyBg,
      body: Column(
        children: [
          const AuthWaveHeader(
            title: 'أهلاً بيك',
            subtitle: 'ادخل علشان تتابع مزرعتك لحظة بلحظة',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedToggle<bool>(
                      options: const [
                        SegmentOption(value: false, label: 'تسجيل الدخول'),
                        SegmentOption(value: true, label: 'حساب جديد'),
                      ],
                      selected: _isRegister,
                      onChanged: (val) {
                        setState(() {
                          _isRegister = val;
                          _formKey.currentState?.reset();
                        });
                      },
                      minHeight: 44,
                      fontSize: 15,
                    ),
                    SizedBox(height: _isRegister ? 12 : 14),
                    if (_isRegister) ...[
                      _FieldLabel(
                        label: 'الاسم',
                        child: _ShadowedField(
                          controller: _nameCtrl,
                          hintText: 'اسمك بالكامل',
                          icon: Icons.person_outline_rounded,
                          validator: (v) => (v?.trim().isEmpty ?? true)
                              ? 'برجاء إدخال الاسم'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FieldLabel(
                        label: 'اسم المزرعة',
                        child: _ShadowedField(
                          controller: _farmCtrl,
                          hintText: 'مثلاً: مزرعة كفر الشيخ',
                          icon: Icons.water_rounded,
                          validator: (v) => (v?.trim().isEmpty ?? true)
                              ? 'برجاء إدخال اسم المزرعة'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _FieldLabel(
                      label: 'البريد الإلكتروني أو رقم الموبايل',
                      child: _ShadowedField(
                        controller: _emailCtrl,
                        hintText: 'example@mail.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        validator: _validateIdentifier,
                      ),
                    ),
                    SizedBox(height: _isRegister ? 12 : 14),
                    _FieldLabel(
                      label: 'كلمة المرور',
                      child: _ShadowedField(
                        controller: _passwordCtrl,
                        hintText:
                            _isRegister ? '8 حروف على الأقل' : '••••••••',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textDirection: TextDirection.ltr,
                        validator: _validatePassword,
                        suffix: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          tooltip: _obscurePassword
                              ? 'إظهار كلمة المرور'
                              : 'إخفاء كلمة المرور',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    if (!_isRegister) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: _showForgotPasswordDialog,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          child: const Text(
                            'نسيت كلمة المرور؟',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 18),
                    const SizedBox(height: 4),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Text(_isRegister ? 'إنشاء الحساب' : 'دخول'),
                    ),
                    if (!_isRegister && AppConfig.useMockData) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _isSubmitting ? null : _demoQuickSignIn,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.linkBlue,
                          minimumSize: const Size(44, 44),
                        ),
                        child: const Text(
                          'دخول سريع بحساب تجريبي',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _ShadowedField extends StatelessWidget {
  const _ShadowedField({
    required this.controller,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textDirection,
    this.validator,
    this.suffix,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextDirection? textDirection;
  final String? Function(String?)? validator;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadow,
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textDirection: textDirection,
        validator: validator,
        style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}
