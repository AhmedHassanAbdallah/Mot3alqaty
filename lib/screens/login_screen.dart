import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  Future<void> _signIn() async {
    final scope = AppScope.of(context);
    setState(() => _busy = true);
    try {
      await scope.account.signIn();
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        showSnack(context, 'فشل تسجيل الدخول: ${e.description ?? e.code.name}',
            error: true);
      }
    } catch (e) {
      if (mounted) showSnack(context, 'فشل تسجيل الدخول: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final account = AppScope.of(context).account;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors.headerGradient,
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 32),
                      FadeSlideIn(
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x40000000),
                                  blurRadius: 30,
                                  offset: Offset(0, 12)),
                            ],
                          ),
                          child: const Icon(Icons.backpack_rounded,
                              size: 58, color: Color(0xFF1F4FB8)),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text('متعلقاتي',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        'سجّل حاجتك وانت داخل من البوابة\nوعلّم عليها وانت خارج',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: .85),
                            fontSize: 15.5,
                            height: 1.6,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 32),
                      const _Feature(Icons.bolt_rounded,
                          'تسجيل سريع', 'اختار كل حاجتك بضغطة واحدة'),
                      const _Feature(Icons.history_rounded, 'سجل كامل',
                          'كل حاجة بتاريخ ووقت دخولها وخروجها'),
                      const _Feature(Icons.cloud_done_rounded, 'نسخة احتياطية',
                          'على Google Drive بتاعك تلقائياً'),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF14286B),
                            disabledBackgroundColor:
                                Colors.white.withValues(alpha: .7),
                          ),
                          onPressed: _busy ? null : _signIn,
                          icon: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : const Icon(Icons.login_rounded),
                          label: const Text('تسجيل الدخول بحساب جوجل',
                              style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.white),
                        onPressed: _busy ? null : account.skipLogin,
                        child: const Text('المتابعة بدون حساب',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.title, this.subtitle);

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: .8),
                        fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
