import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import 'fmt.dart';

void showSnack(BuildContext context, String text,
    {SnackBarAction? action, bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(text),
    action: action,
    backgroundColor: error ? Theme.of(context).colorScheme.error : null,
  ));
}

/// اختيار تاريخ ووقت.
Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 1),
    helpText: 'اختار التاريخ',
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    helpText: 'اختار الوقت',
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  String? message,
  String ok = 'تأكيد',
  bool destructive = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// بيدور على نسخة احتياطية على الدرايف ويعرض على المستخدم يرجعها.
/// [onlyIfEmpty]: يسأل بس لو مفيش بيانات على الجهاز (بعد أول تسجيل دخول).
Future<void> offerRestore(BuildContext context, {bool onlyIfEmpty = false}) async {
  final scope = AppScope.of(context);
  if (onlyIfEmpty && !scope.store.isEmpty) return;
  DateTime? remote;
  try {
    remote = await scope.account.remoteBackupTime();
  } catch (e) {
    if (context.mounted && !onlyIfEmpty) {
      showSnack(context, 'معرفتش أوصل للدرايف: $e', error: true);
    }
    return;
  }
  if (!context.mounted) return;
  if (remote == null) {
    if (!onlyIfEmpty) showSnack(context, 'مفيش نسخة احتياطية على الدرايف لسه');
    return;
  }
  final ok = await confirm(
    context,
    title: 'استرجاع النسخة الاحتياطية',
    message: 'لقيت نسخة احتياطية على Google Drive بتاريخ\n'
        '${Fmt.dateTime(remote)}\n\n'
        '${scope.store.isEmpty ? 'تحب ترجعها؟' : 'البيانات اللي على الموبايل دلوقتي هتتستبدل بيها. تكمل؟'}',
    ok: 'استرجاع',
  );
  if (!ok || !context.mounted) return;
  try {
    final n = await scope.account.restore();
    if (context.mounted) showSnack(context, 'تم استرجاع ${n ?? 0} عنصر');
  } catch (e) {
    if (context.mounted) showSnack(context, 'فشل الاسترجاع: $e', error: true);
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      this.subtitle,
      this.action});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  size: 54, color: scheme.primary.withValues(alpha: .7)),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
