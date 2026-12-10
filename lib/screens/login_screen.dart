import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../widgets/common.dart';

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
      if (mounted) await offerRestore(context, onlyIfEmpty: true);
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
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final account = AppScope.of(context).account;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Icon(Icons.backpack_rounded,
                      size: 64, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(height: 24),
                Text('متعلقاتي',
                    style: text.headlineLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Text(
                  'سجّل متعلقاتك الشخصية وانت داخل من البوابة،\n'
                  'وعلّم عليها وانت خارج.. وكل حاجة بتاريخها.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _signIn,
                    icon: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.login_rounded),
                    label: const Text('تسجيل الدخول بحساب جوجل',
                        style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_done_outlined,
                        size: 18, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'بياناتك بتتنسخ احتياطي على Google Drive بتاعك',
                        style: text.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: _busy ? null : account.skipLogin,
                  child: const Text('المتابعة بدون حساب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
