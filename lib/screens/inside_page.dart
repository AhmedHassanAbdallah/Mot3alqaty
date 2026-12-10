import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import '../widgets/item_visuals.dart';
import '../widgets/sync_badge.dart';
import '../widgets/ui.dart';
import 'item_form.dart';
import 'quick_add_sheet.dart';

/// الصفحة الرئيسية: الحاجات اللي معايا جوه دلوقتي.
class InsidePage extends StatelessWidget {
  const InsidePage({super.key, required this.onOpenAccount});

  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store;
    final account = scope.account;
    final items = store.inside;
    final colors = AppColors.of(context);
    final firstName = account.user?.displayName?.trim().split(' ').first;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstName == null || firstName.isEmpty
                                ? '${Fmt.greeting()} 👋'
                                : '${Fmt.greeting()} يا $firstName 👋',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            Fmt.date(DateTime.now()),
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: .8)),
                          ),
                        ],
                      ),
                    ),
                    SyncBadge(account: account, onOpenAccount: onOpenAccount),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    GlassStat(
                      icon: Icons.backpack_rounded,
                      value: '${items.length}',
                      label: 'معايا جوه',
                    ),
                    const SizedBox(width: 12),
                    GlassStat(
                      icon: Icons.logout_rounded,
                      value: '${store.exitedToday}',
                      label: 'خرجت النهارده',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 80),
              child: EmptyState(
                icon: Icons.backpack_outlined,
                title: 'مفيش حاجة مسجلة جوه',
                subtitle: 'وانت داخل من البوابة، سجّل الحاجات اللي معاك بضغطة',
                action: FilledButton.icon(
                  onPressed: () => showQuickAdd(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('تسجيل دخول متعلقات'),
                ),
              ),
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: SectionTitle(
              'الحاجات اللي جوه',
              trailing: items.length > 1
                  ? TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: colors.exit),
                      onPressed: () => _checkOutAll(context, items),
                      icon: const Icon(Icons.done_all_rounded, size: 20),
                      label: const Text('خروج الكل'),
                    )
                  : null,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => FadeSlideIn(
                key: ValueKey(items[i].id),
                child: _InsideCard(item: items[i]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 110),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swipe_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text('اسحب الكارت يمين أو شمال لتسجيل الخروج',
                      style: TextStyle(
                          fontSize: 12.5,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _checkOutAll(BuildContext context, List<Item> items) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(
      context,
      title: 'خروج الكل',
      message:
          'هتسجل خروج ${items.length} حاجات دلوقتي (${Fmt.time(DateTime.now())}).',
      ok: 'خروج الكل',
    );
    if (!ok) return;
    final ids = await store.checkOutAll();
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    showSnack(
      context,
      'تم تسجيل خروج ${ids.length} حاجات ✔',
      action: SnackBarAction(
          label: 'تراجع', onPressed: () => store.undoCheckOut(ids)),
    );
  }
}

class _InsideCard extends StatelessWidget {
  const _InsideCard({required this.item});

  final Item item;

  Future<void> _checkOut(BuildContext context, {DateTime? at}) async {
    final store = AppScope.of(context).store;
    HapticFeedback.mediumImpact();
    await store.checkOut(item.id, at: at);
    if (!context.mounted) return;
    showSnack(
      context,
      'خرج "${item.name}" واتنقل للسجل',
      action: SnackBarAction(
          label: 'تراجع', onPressed: () => store.undoCheckOut([item.id])),
    );
  }

  Future<void> _checkOutAt(BuildContext context) async {
    final d = await pickDateTime(context, DateTime.now());
    if (d == null || !context.mounted) return;
    if (d.isBefore(item.entryAt)) {
      showSnack(context, 'وقت الخروج لازم يكون بعد وقت الدخول', error: true);
      return;
    }
    await _checkOut(context, at: d);
  }

  Future<void> _delete(BuildContext context) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(context,
        title: 'حذف "${item.name}"؟',
        message: 'هيتمسح نهائي ومش هيتحط في السجل.',
        ok: 'حذف',
        destructive: true);
    if (!ok) return;
    final removed = await store.delete(item.id);
    if (!context.mounted || removed == null) return;
    showSnack(context, 'اتمسح',
        action: SnackBarAction(
            label: 'تراجع', onPressed: () => store.restoreItem(removed)));
  }

  void _menu(BuildContext context) {
    final colors = AppColors.of(context);
    showActionsSheet(
      context,
      header: ListTile(
        leading: ItemAvatar(name: item.name, size: 44),
        title: Text(item.name,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('دخل ${Fmt.dateTime(item.entryAt)}'),
      ),
      actions: [
        SheetAction(Icons.logout_rounded, 'خروج دلوقتي',
            () => _checkOut(context),
            color: colors.exit),
        SheetAction(Icons.schedule_rounded, 'خروج بوقت معين',
            () => _checkOutAt(context)),
        SheetAction(Icons.edit_outlined, 'تعديل',
            () => showItemForm(context, item: item)),
        SheetAction(Icons.delete_outline_rounded, 'حذف', () => _delete(context),
            color: Theme.of(context).colorScheme.error),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    Widget swipeBg(AlignmentGeometry align) => Container(
          alignment: align,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: colors.exit,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.logout_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('خروج',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ],
          ),
        );

    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      background: swipeBg(AlignmentDirectional.centerStart),
      secondaryBackground: swipeBg(AlignmentDirectional.centerEnd),
      onDismissed: (_) => _checkOut(context),
      child: SoftCard(
        onTap: () => _menu(context),
        onLongPress: () => showItemForm(context, item: item),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          children: [
            ItemAvatar(name: item.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16.5, fontWeight: FontWeight.w800)),
                      ),
                      if (item.quantity > 1) ...[
                        const SizedBox(width: 6),
                        Pill(
                          text: '×${item.quantity}',
                          color: scheme.primary,
                          background: scheme.primary.withValues(alpha: .1),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: colors.entry, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${Fmt.dayLabel(item.entryAt)} ${Fmt.time(item.entryAt)} · ${Fmt.since(item.entryAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  if (item.notes.isNotEmpty)
                    Text(item.notes,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => _checkOut(context),
              style: FilledButton.styleFrom(
                backgroundColor: colors.exitSoft,
                foregroundColor: colors.exit,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 42),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout_rounded, size: 18),
                  SizedBox(width: 6),
                  Text('خروج'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
