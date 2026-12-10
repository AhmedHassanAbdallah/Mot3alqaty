import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_folder.dart';
import '../widgets/fmt.dart';
import '../widgets/item_visuals.dart';
import '../widgets/sync_badge.dart';
import '../widgets/ui.dart';
import 'item_form.dart';
import 'quick_add_sheet.dart';

/// الصفحة الرئيسية: الحاجات اللي معايا جوه دلوقتي، متجمعة في مجلدات حسب يوم الدخول.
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

    // تجميع حسب يوم الدخول (الأحدث الأول).
    final groups = <DateTime, List<Item>>{};
    for (final i in items) {
      final d = DateTime(i.entryAt.year, i.entryAt.month, i.entryAt.day);
      groups.putIfAbsent(d, () => []).add(i);
    }
    final today = DateTime.now();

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
                                ? Fmt.greeting()
                                : '${Fmt.greeting()} يا $firstName',
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            Fmt.date(DateTime.now()),
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: .8)),
                          ),
                        ],
                      ),
                    ),
                    SyncBadge(account: account, onOpenAccount: onOpenAccount),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    GlassStat(
                      icon: Icons.backpack_rounded,
                      value: '${items.length}',
                      label: 'معايا جوه',
                    ),
                    const SizedBox(width: 10),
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
                      onPressed: () => _checkOutMany(context, items),
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: const Text('خروج الكل'),
                    )
                  : null,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            sliver: SliverList.separated(
              itemCount: groups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, gi) {
                final day = groups.keys.elementAt(gi);
                final list = groups[day]!;
                if (list.length == 1) {
                  return FadeSlideIn(
                    key: ValueKey(list.first.id),
                    child: InsideCard(item: list.first),
                  );
                }
                final isToday = Fmt.sameDay(day, today);
                return FadeSlideIn(
                  key: ValueKey('folder-$day'),
                  child: DayFolder(
                    title: 'دخلت ${Fmt.dayLabel(day)}',
                    items: list,
                    accent: colors.entry,
                    initiallyExpanded: isToday,
                    action: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        style:
                            TextButton.styleFrom(foregroundColor: colors.exit),
                        onPressed: () => _checkOutMany(context, list),
                        icon: const Icon(Icons.done_all_rounded, size: 18),
                        label: Text('خروج المجلد كله (${list.length})'),
                      ),
                    ),
                    children: [
                      for (final i in list)
                        InsideCard(key: ValueKey(i.id), item: i, flat: true),
                    ],
                  ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 110),
              child: Text(
                'اسحب أي حاجة يمين أو شمال لتسجيل خروجها • اضغط عليها للاختيارات',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _checkOutMany(BuildContext context, List<Item> list) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(
      context,
      title: 'تسجيل خروج ${list.length} حاجات',
      message: '${list.map((e) => e.name).join('، ')}\n\n'
          'وقت الخروج: دلوقتي (${Fmt.time(DateTime.now())})',
      ok: 'خروج',
    );
    if (!ok) return;
    final now = DateTime.now();
    for (final i in list) {
      await store.checkOut(i.id, at: now);
    }
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    showSnack(
      context,
      'تم تسجيل خروج ${list.length} حاجات ✔',
      action: SnackBarAction(
          label: 'تراجع',
          onPressed: () => store.undoCheckOut(list.map((e) => e.id))),
    );
  }
}

class InsideCard extends StatelessWidget {
  const InsideCard({super.key, required this.item, this.flat = false});

  final Item item;
  final bool flat;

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
    final scope = AppScope.of(context);
    final hasPhoto = scope.photos.file(item.photo) != null;
    showActionsSheet(
      context,
      header: ListTile(
        leading: ItemAvatar(name: item.name, photo: item.photo, size: 44),
        title: Text(item.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('دخل ${Fmt.dateTime(item.entryAt)}'),
      ),
      actions: [
        SheetAction(Icons.logout_rounded, 'خروج دلوقتي',
            () => _checkOut(context),
            color: colors.exit),
        SheetAction(Icons.schedule_rounded, 'خروج بوقت معين',
            () => _checkOutAt(context)),
        if (scope.photos.supported)
          SheetAction(
              hasPhoto
                  ? Icons.image_outlined
                  : Icons.add_photo_alternate_outlined,
              hasPhoto ? 'تغيير الصورة' : 'إضافة صورة',
              () => editItemPhoto(context, item)),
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
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: colors.exit,
            borderRadius: BorderRadius.circular(flat ? 16 : 20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.logout_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('خروج',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      background: swipeBg(AlignmentDirectional.centerStart),
      secondaryBackground: swipeBg(AlignmentDirectional.centerEnd),
      onDismissed: (_) => _checkOut(context),
      child: SoftCard(
        flat: flat,
        onTap: () => _menu(context),
        onLongPress: () => showItemForm(context, item: item),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ItemAvatar(name: item.name, photo: item.photo, size: 46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.quantity > 1
                        ? '${item.name}  ×${item.quantity}'
                        : item.name,
                    maxLines: 2,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsetsDirectional.only(end: 5),
                          decoration: BoxDecoration(
                              color: colors.entry, shape: BoxShape.circle),
                        ),
                      ),
                      TextSpan(
                          text: flat
                              ? Fmt.time(item.entryAt)
                              : '${Fmt.dayLabel(item.entryAt)} ${Fmt.time(item.entryAt)}'),
                      TextSpan(text: ' • ${Fmt.since(item.entryAt)}'),
                    ]),
                    style: TextStyle(
                        fontSize: 12.5, color: scheme.onSurfaceVariant),
                  ),
                  if (item.notes.isNotEmpty)
                    Text(item.notes,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            FilledButton(
              onPressed: () => _checkOut(context),
              style: FilledButton.styleFrom(
                backgroundColor: colors.exitSoft,
                foregroundColor: colors.exit,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 38),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout_rounded, size: 16),
                  SizedBox(width: 4),
                  Text('خروج', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
