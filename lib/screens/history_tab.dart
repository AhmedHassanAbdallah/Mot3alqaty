import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import 'item_form.dart';

/// سجل المتعلقات اللي خرجت، متقسم حسب يوم الخروج.
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key, required this.items});

  final List<Item> items;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab>
    with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reEnter(Item item) async {
    final store = AppScope.of(context).store;
    final added = await store.reEnter(item);
    if (!mounted) return;
    showSnack(context, 'اتسجل دخول "${item.name}" تاني دلوقتي',
        action: SnackBarAction(
            label: 'تراجع', onPressed: () => store.delete(added.id)));
  }

  Future<void> _delete(Item item) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(context,
        title: 'حذف من السجل؟',
        message: '"${item.name}" هيتمسح من السجل نهائي.',
        ok: 'حذف',
        destructive: true);
    if (!ok) return;
    final removed = await store.delete(item.id);
    if (!mounted || removed == null) return;
    showSnack(context, 'اتمسح من السجل',
        action: SnackBarAction(
            label: 'تراجع', onPressed: () => store.restoreItem(removed)));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final q = _search.text.trim();
    final items = q.isEmpty
        ? widget.items
        : widget.items
            .where((i) => i.name.contains(q) || i.notes.contains(q))
            .toList();

    if (widget.items.isEmpty) {
      return const EmptyState(
        icon: Icons.history,
        title: 'السجل فاضي',
        subtitle: 'أي حاجة تعلّم عليها "خروج" هتظهر هنا بتاريخ دخولها وخروجها',
      );
    }

    // تقسيم حسب يوم الخروج.
    final groups = <String, List<Item>>{};
    for (final i in items) {
      groups.putIfAbsent(Fmt.dayLabel(i.exitAt!), () => []).add(i);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'دوّر في السجل...',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('مفيش نتايج')),
          ),
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              'خرج ${entry.key}',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: scheme.primary),
            ),
          ),
          for (final item in entry.value)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => showItemForm(context, item: item),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.quantity > 1
                                  ? '${item.name}  ×${item.quantity}'
                                  : item.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            _line(context, Icons.login_rounded, 'دخول:',
                                Fmt.dateTime(item.entryAt), scheme.primary),
                            const SizedBox(height: 2),
                            _line(context, Icons.logout_rounded, 'خروج:',
                                Fmt.dateTime(item.exitAt!), scheme.tertiary),
                            const SizedBox(height: 2),
                            Text(
                              'فضل جوه ${Fmt.duration(item.exitAt!.difference(item.entryAt))}',
                              style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12),
                            ),
                            if (item.notes.isNotEmpty)
                              Text(item.notes,
                                  style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 13)),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          switch (v) {
                            case 'again':
                              _reEnter(item);
                            case 'edit':
                              showItemForm(context, item: item);
                            case 'delete':
                              _delete(item);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'again',
                              child: ListTile(
                                  leading: Icon(Icons.replay),
                                  title: Text('دخّلها تاني النهارده'))),
                          PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                  leading: Icon(Icons.edit_outlined),
                                  title: Text('تعديل'))),
                          PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                  leading: Icon(Icons.delete_outline),
                                  title: Text('حذف من السجل'))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _line(BuildContext context, IconData icon, String label, String value,
      Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        const SizedBox(width: 4),
        Flexible(child: Text(value)),
      ],
    );
  }
}
