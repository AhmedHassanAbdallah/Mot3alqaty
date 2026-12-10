import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../services/account_service.dart';
import '../services/appearance.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import '../widgets/ui.dart';

/// صفحة الحساب والنسخ الاحتياطي.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _signingIn = false;

  Future<void> _signIn() async {
    final account = AppScope.of(context).account;
    setState(() => _signingIn = true);
    try {
      await account.signIn();
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        showSnack(context, 'فشل تسجيل الدخول: ${e.description ?? e.code.name}',
            error: true);
      }
    } catch (e) {
      if (mounted) showSnack(context, 'فشل تسجيل الدخول: $e', error: true);
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  Future<void> _backup() async {
    final account = AppScope.of(context).account;
    try {
      await account.backupNow();
      if (mounted) showSnack(context, 'تم النسخ الاحتياطي على الدرايف ✔');
    } catch (e) {
      if (mounted) showSnack(context, 'فشل النسخ: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final account = scope.account;
    final store = scope.store;
    final user = account.user;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: GradientHeader(
            bottomPadding: 28,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .6), width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white.withValues(alpha: .2),
                    backgroundImage: user?.photoUrl == null
                        ? null
                        : NetworkImage(user!.photoUrl!),
                    child: user?.photoUrl != null
                        ? null
                        : Icon(
                            user == null
                                ? Icons.person_outline_rounded
                                : Icons.person_rounded,
                            size: 40,
                            color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user == null
                      ? 'مش متسجل دخول'
                      : (user.displayName ?? user.email),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(
                  user == null
                      ? 'سجّل دخول عشان بياناتك تتنسخ على الدرايف'
                      : user.email,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: .8)),
                ),
                if (user == null) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF14286B),
                      minimumSize: const Size(220, 50),
                    ),
                    onPressed: _signingIn ? null : _signIn,
                    icon: _signingIn
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.login_rounded),
                    label: const Text('تسجيل الدخول بجوجل'),
                  ),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList.list(
            children: [
              const SectionTitle('النسخ الاحتياطي على Google Drive'),
              SoftCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _StatusIcon(account: account),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_statusTitle(account),
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                              Text(
                                account.lastBackupAt == null
                                    ? 'لسه متعملش نسخة'
                                    : 'آخر نسخة: ${Fmt.dayLabel(account.lastBackupAt!)} ${Fmt.time(account.lastBackupAt!)}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: user == null ||
                                    account.backupStatus == BackupStatus.working
                                ? null
                                : _backup,
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 48)),
                            icon: const Icon(Icons.cloud_upload_rounded),
                            label: const Text('انسخ دلوقتي'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                user == null ? null : () => offerRestore(context),
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48)),
                            icon: const Icon(Icons.cloud_download_rounded),
                            label: const Text('استرجاع'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('نسخ تلقائي',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('بعد كل دخول أو خروج لأي حاجة'),
                      value: account.autoBackup,
                      onChanged: user == null ? null : account.setAutoBackup,
                    ),
                  ],
                ),
              ),
              const SectionTitle('شكل التطبيق'),
              _AppearanceCard(appearance: scope.appearance),
              const SectionTitle('إحصائيات'),
              Row(
                children: [
                  _StatTile(
                      icon: Icons.backpack_rounded,
                      color: colors.entry,
                      value: '${store.inside.length}',
                      label: 'جوه دلوقتي'),
                  const SizedBox(width: 10),
                  _StatTile(
                      icon: Icons.logout_rounded,
                      color: colors.exit,
                      value: '${store.exitedToday}',
                      label: 'خرجت النهارده'),
                  const SizedBox(width: 10),
                  _StatTile(
                      icon: Icons.history_rounded,
                      color: scheme.primary,
                      value: '${store.history.length}',
                      label: 'في السجل'),
                ],
              ),
              if (user != null) ...[
                const SizedBox(height: 20),
                SoftCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    leading: Icon(Icons.logout_rounded, color: scheme.error),
                    title: Text('تسجيل خروج من الحساب',
                        style: TextStyle(
                            color: scheme.error, fontWeight: FontWeight.w700)),
                    onTap: () async {
                      final ok = await confirm(context,
                          title: 'تسجيل خروج من الحساب؟',
                          message:
                              'بياناتك هتفضل على الموبايل، بس النسخ الاحتياطي هيقف.',
                          ok: 'تسجيل خروج',
                          destructive: true);
                      if (ok) await account.signOut();
                    },
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Center(
                child: Text('متعلقاتي • الإصدار 1.2.1',
                    style: TextStyle(color: scheme.outline, fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _statusTitle(AccountService a) {
    if (!a.isSignedIn) return 'النسخ الاحتياطي متوقف';
    return switch (a.backupStatus) {
      BackupStatus.working => 'جاري النسخ...',
      BackupStatus.failed => 'آخر محاولة فشلت',
      _ => a.autoBackup ? 'بياناتك متأمنة' : 'النسخ التلقائي مقفول',
    };
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.account});

  final AccountService account;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (IconData icon, Color color) = !account.isSignedIn
        ? (Icons.cloud_off_rounded, scheme.outline)
        : switch (account.backupStatus) {
            BackupStatus.failed => (Icons.error_outline_rounded, scheme.error),
            BackupStatus.working => (Icons.cloud_sync_rounded, scheme.primary),
            _ => (Icons.verified_rounded, colors.entry),
          };
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: account.backupStatus == BackupStatus.working
          ? Padding(
              padding: const EdgeInsets.all(13),
              child: CircularProgressIndicator(strokeWidth: 2.5, color: color))
          : Icon(icon, color: color, size: 26),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(
      {required this.icon,
      required this.color,
      required this.value,
      required this.label});

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, height: 1.3)),
            Text(label,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.appearance});

  final Appearance appearance;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: appearance,
      builder: (context, _) => SoftCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('الخط', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final f in AppFont.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _Choice(
                  selected: appearance.font == f,
                  onTap: () => appearance.setFont(f),
                  child: Text(
                    '${f.label} — متعلقاتي 123',
                    style: TextStyle(
                        fontFamily: f.family ?? '',
                        fontSize: 14,
                        color: appearance.font == f ? scheme.primary : null,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            const Text('حجم الكلام',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SegmentedButton<TextSize>(
              showSelectedIcon: false,
              segments: [
                for (final s in TextSize.values)
                  ButtonSegment(value: s, label: Text(s.label)),
              ],
              selected: {appearance.size},
              onSelectionChanged: (v) => appearance.setSize(v.first),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
      {required this.selected, required this.onTap, required this.child});

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: .08)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: selected ? scheme.primary : scheme.outline),
              const SizedBox(width: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
