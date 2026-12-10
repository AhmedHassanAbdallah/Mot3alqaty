import 'package:material_ui/material_ui.dart';

import '../services/account_service.dart';
import 'common.dart';
import 'fmt.dart';

/// أيقونة حالة النسخ الاحتياطي (للهيدر).
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.account, required this.onOpenAccount});

  final AccountService account;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String tip, VoidCallback onTap) = !account.isSignedIn
        ? (Icons.cloud_off_rounded, 'مفيش نسخ احتياطي - سجّل دخول', onOpenAccount)
        : switch (account.backupStatus) {
            BackupStatus.working => (
                Icons.cloud_sync_rounded,
                'جاري النسخ الاحتياطي...',
                () {}
              ),
            BackupStatus.failed => (
                Icons.cloud_off_rounded,
                'فشل النسخ الاحتياطي - اضغط للمحاولة تاني',
                () async {
                  try {
                    await account.backupNow();
                    if (context.mounted) showSnack(context, 'تم النسخ الاحتياطي');
                  } catch (e) {
                    if (context.mounted) {
                      showSnack(context, 'فشل النسخ: $e', error: true);
                    }
                  }
                }
              ),
            _ => (
                Icons.cloud_done_rounded,
                account.lastBackupAt == null
                    ? 'النسخ الاحتياطي شغال'
                    : 'آخر نسخة: ${Fmt.dateTime(account.lastBackupAt!)}',
                onOpenAccount
              ),
          };
    final failed =
        account.isSignedIn && account.backupStatus == BackupStatus.failed;
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: failed
                ? Colors.red.withValues(alpha: .35)
                : Colors.white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(14),
          ),
          child: account.backupStatus == BackupStatus.working
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: Colors.white))
              : Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}
