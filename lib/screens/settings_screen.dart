import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../services/account_service.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final account = scope.account;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListenableBuilder(
        listenable: Listenable.merge([account, scope.store]),
        builder: (context, _) {
          final scheme = Theme.of(context).colorScheme;
          final user = account.user;
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              _Header('الحساب'),
              Card(
                child: user == null
                    ? ListTile(
                        leading: const CircleAvatar(
                            child: Icon(Icons.person_outline)),
                        title: const Text('مش متسجل دخول'),
                        subtitle: const Text(
                            'سجّل دخول بحساب جوجل عشان بياناتك تتنسخ على الدرايف'),
                        trailing: FilledButton(
                          onPressed: () => _signIn(context),
                          child: const Text('دخول'),
                        ),
                      )
                    : ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user.photoUrl == null
                              ? null
                              : NetworkImage(user.photoUrl!),
                          child: user.photoUrl == null
                              ? Text(_initial(user))
                              : null,
                        ),
                        title: Text(user.displayName ?? user.email),
                        subtitle: Text(user.email),
                        trailing: TextButton(
                          onPressed: () async {
                            final ok = await confirm(context,
                                title: 'تسجيل خروج من الحساب؟',
                                message:
                                    'بياناتك هتفضل على الموبايل، بس النسخ الاحتياطي هيقف.',
                                ok: 'تسجيل خروج');
                            if (ok) await account.signOut();
                          },
                          child: const Text('تسجيل خروج'),
                        ),
                      ),
              ),
              _Header('النسخ الاحتياطي على Google Drive'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.sync),
                      title: const Text('نسخ احتياطي تلقائي'),
                      subtitle:
                          const Text('بعد كل تسجيل دخول أو خروج لأي حاجة'),
                      value: account.autoBackup,
                      onChanged: user == null ? null : account.setAutoBackup,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: account.backupStatus == BackupStatus.working
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.cloud_upload_outlined),
                      title: const Text('انسخ دلوقتي'),
                      subtitle: Text(
                        account.backupStatus == BackupStatus.failed
                            ? 'آخر محاولة فشلت'
                            : account.lastBackupAt == null
                                ? 'لسه متعملش نسخة'
                                : 'آخر نسخة: ${Fmt.dateTime(account.lastBackupAt!)}',
                        style: account.backupStatus == BackupStatus.failed
                            ? TextStyle(color: scheme.error)
                            : null,
                      ),
                      enabled: user != null &&
                          account.backupStatus != BackupStatus.working,
                      onTap: () async {
                        try {
                          await account.backupNow();
                          if (context.mounted) {
                            showSnack(context, 'تم النسخ الاحتياطي على الدرايف');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            showSnack(context, 'فشل النسخ: $e', error: true);
                          }
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.cloud_download_outlined),
                      title: const Text('استرجاع من الدرايف'),
                      subtitle: const Text(
                          'يرجّع آخر نسخة احتياطية (مفيد لو غيرت الموبايل)'),
                      enabled: user != null,
                      onTap: () => offerRestore(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                child: Text(
                  'النسخة بتتحفظ في ملف اسمه Mot3alqaty_backup.json على Google Drive بتاعك.',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                ),
              ),
              _Header('إحصائيات'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.backpack_outlined),
                      title: const Text('معايا جوه دلوقتي'),
                      trailing: Text('${scope.store.inside.length}',
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('في السجل'),
                      trailing: Text('${scope.store.history.length}',
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text('متعلقاتي • الإصدار 1.0',
                    style: TextStyle(color: scheme.outline)),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  static String _initial(GoogleSignInAccount u) {
    final n = (u.displayName ?? u.email).trim();
    return n.isEmpty ? '?' : n.characters.first.toUpperCase();
  }

  Future<void> _signIn(BuildContext context) async {
    final account = AppScope.of(context).account;
    try {
      await account.signIn();
      if (context.mounted) await offerRestore(context, onlyIfEmpty: true);
    } on GoogleSignInException catch (e) {
      if (context.mounted && e.code != GoogleSignInExceptionCode.canceled) {
        showSnack(context, 'فشل تسجيل الدخول: ${e.description ?? e.code.name}',
            error: true);
      }
    } catch (e) {
      if (context.mounted) showSnack(context, 'فشل تسجيل الدخول: $e', error: true);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
