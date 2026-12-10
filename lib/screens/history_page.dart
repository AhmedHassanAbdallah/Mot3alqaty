import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import '../widgets/item_visuals.dart';
import '../widgets/ui.dart';
import 'item_form.dart';

enum _Range { all, today, week, month }

/// سجل المتعلقات اللي خرجت، متقسم حسب يوم الخروج.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  _Range _range = _Range.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _inRange(Item i) {
    if (_range == _Range.all) return true;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final from = switch (_range) {
      _Range.today => today,
      _Range.week => today.subtract(const Duration(days: 6)),
      _Range.month => today.subtract(const Duration(days: 29)),
      _Range.all => DateTime(2000),
    };
    return !i.exitAt!.isBefore(from);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final scheme = Theme.of(context).colorScheme;
    final all = store.history;
    final q = _search.text.trim();
    final items = all
        .where(_inRange)
        .where((i) => q.isEmpty || i.name.contains(q) || i.notes.contains(q))
        .toList();

    final groups = <String, List<Item>>{};
    for (final i in items) {
      groups.putIfAbsent(Fmt.dayLabel(i.exitAt!), () => []).add(i);
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: GradientHeader(
            bottomPadding: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('سجل المتعلقات',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text(
                  all.isEmpty
                      ? 'لسه مفيش حاجة خرجت'
                      : 'فيه ${all.length} عملية خروج متسجلة',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: .8)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: 'دوّر على حاجة...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                for (final (r, label) in const [
                  (_Range.all, 'الكل'),
                  (_Range.today, 'النهارده'),
                  (_Range.week, 'آخر 7 أيام'),
                  (_Range.month, 'آخر 30 يوم'),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _range == r,
                      showCheckmark: false,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _range = r);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (all.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.history_rounded,
              title: 'السجل فاضي',
              subtitle:
                  'أي حاجة تسجّل خروجها هتظهر هنا بتاريخ دخولها وخروجها',
            ),
          )
        else if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
                icon: Icons.search_off_rounded, title: 'مفيش نتايج'),
          )
        else
          for (final entry in groups.entries) ...[
            SliverToBoxAdapter(
              child: SectionTitle(
                entry.key,
                trailing: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Pill(
                    text: '${entry.value.length}',
                    color: scheme.primary,
                    background: scheme.primary.withValues(alpha: .1),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: entry.value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => FadeSlideIn(
                  key: ValueKey(entry.value[i].id),
                  child: _HistoryCard(item: entry.value[i]),
                ),
              ),
            ),
          ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});

  final Item item;

  Future<void> _reEnter(BuildContext context) async {
    final store = AppScope.of(context).store;
    final added = await store.reEnter(item);
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    showSnack(context, 'اتسجل دخول "${item.name}" تاني دلوقتي',
        action: SnackBarAction(
            label: 'تراجع', onPressed: () => store.delete(added.id)));
  }

  Future<void> _delete(BuildContext context) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(context,
        title: 'حذف من السجل؟',
        message: '"${item.name}" هيتمسح من السجل نهائي.',
        ok: 'حذف',
        destructive: true);
    if (!ok) return;
    final removed = await store.delete(item.id);
    if (!context.mounted || removed == null) return;
    showSnack(context, 'اتمسح من السجل',
        action: SnackBarAction(
            label: 'تراجع', onPressed: () => store.restoreItem(removed)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final exit = item.exitAt!;
    final sameDay = Fmt.sameDay(item.entryAt, exit);
    final entryText = sameDay
        ? Fmt.time(item.entryAt)
        : '${Fmt.shortDate(item.entryAt)} ${Fmt.time(item.entryAt)}';

    return SoftCard(
      onTap: () => showActionsSheet(
        context,
        header: ListTile(
          leading: ItemAvatar(name: item.name, size: 44),
          title: Text(item.name,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(
              'دخل ${Fmt.dateTime(item.entryAt)}\nخرج ${Fmt.dateTime(exit)}'),
          isThreeLine: true,
        ),
        actions: [
          SheetAction(Icons.replay_rounded, 'دخّلها تاني دلوقتي',
              () => _reEnter(context),
              color: colors.entry),
          SheetAction(Icons.edit_outlined, 'تعديل',
              () => showItemForm(context, item: item)),
          SheetAction(Icons.delete_outline_rounded, 'حذف من السجل',
              () => _delete(context),
              color: scheme.error),
        ],
      ),
      child: Row(
        children: [
          ItemAvatar(name: item.name, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.quantity > 1
                            ? '${item.name}  ×${item.quantity}'
                            : item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      Fmt.duration(exit.difference(item.entryAt)),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Pill(
                      icon: Icons.login_rounded,
                      text: entryText,
                      color: colors.entry,
                      background: colors.entrySoft,
                    ),
                    Icon(Icons.arrow_forward_rounded,
                        size: 16, color: scheme.outline),
                    Pill(
                      icon: Icons.logout_rounded,
                      text: Fmt.time(exit),
                      color: colors.exit,
                      background: colors.exitSoft,
                    ),
                  ],
                ),
                if (item.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(item.notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
