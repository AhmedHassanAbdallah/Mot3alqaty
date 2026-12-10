import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../services/account_service.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import 'history_tab.dart';
import 'item_form.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this)
    ..addListener(() => setState(() {}));

  AccountService? _account;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final account = AppScope.of(context).account;
    if (_account != account) {
      _account?.removeListener(_maybeOfferRestore);
      _account = account..addListener(_maybeOfferRestore);
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _maybeOfferRestore());
    }
  }

  /// بعد أول تسجيل دخول: لو الموبايل فاضي ولقينا نسخة على الدرايف نعرض نرجعها.
  void _maybeOfferRestore() {
    final account = _account;
    if (!mounted || account == null || !account.pendingRestoreOffer) return;
    account.pendingRestoreOffer = false;
    offerRestore(context, onlyIfEmpty: true);
  }

  @override
  void dispose() {
    _account?.removeListener(_maybeOfferRestore);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.store, scope.account]),
      builder: (context, _) {
        final inside = scope.store.inside;
        final history = scope.store.history;
        return Scaffold(
          appBar: AppBar(
            title: const Text('متعلقاتي',
                style: TextStyle(fontWeight: FontWeight.bold)),
            leading: _SyncIndicator(account: scope.account),
            actions: [
              IconButton(
                tooltip: 'الإعدادات',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
            bottom: TabBar(
              controller: _tabs,
              tabs: [
                Tab(
                  icon: const Icon(Icons.backpack_outlined),
                  text: 'معايا جوه (${inside.length})',
                ),
                Tab(
                  icon: const Icon(Icons.history),
                  text: 'سجل المتعلقات (${history.length})',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabs,
            children: [
              _InsideTab(items: inside),
              HistoryTab(items: history),
            ],
          ),
          floatingActionButton: _tabs.index == 0
              ? FloatingActionButton.extended(
                  onPressed: () => showItemForm(context),
                  icon: const Icon(Icons.add),
                  label: const Text('تسجيل دخول متعلقات'),
                )
              : null,
        );
      },
    );
  }
}

class _SyncIndicator extends StatelessWidget {
  const _SyncIndicator({required this.account});

  final AccountService account;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!account.isSignedIn) {
      return IconButton(
        tooltip: 'مش متسجل دخول - مفيش نسخ احتياطي',
        icon: Icon(Icons.cloud_off_outlined, color: scheme.outline),
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SettingsScreen())),
      );
    }
    return switch (account.backupStatus) {
      BackupStatus.working => const Padding(
          padding: EdgeInsets.all(18),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      BackupStatus.failed => IconButton(
          tooltip: 'فشل النسخ الاحتياطي - اضغط للمحاولة تاني',
          icon: Icon(Icons.cloud_off, color: scheme.error),
          onPressed: () async {
            try {
              await account.backupNow();
              if (context.mounted) showSnack(context, 'تم النسخ الاحتياطي');
            } catch (e) {
              if (context.mounted) {
                showSnack(context, 'فشل النسخ: $e', error: true);
              }
            }
          },
        ),
      _ => IconButton(
          tooltip: account.lastBackupAt == null
              ? 'متسجل دخول'
              : 'آخر نسخة احتياطية: ${Fmt.dateTime(account.lastBackupAt!)}',
          icon: Icon(Icons.cloud_done_outlined, color: scheme.primary),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
    };
  }
}

class _InsideTab extends StatelessWidget {
  const _InsideTab({required this.items});

  final List<Item> items;

  Future<void> _checkOut(BuildContext context, Item item) async {
    final store = AppScope.of(context).store;
    await store.checkOut(item.id);
    if (!context.mounted) return;
    showSnack(
      context,
      'تم تسجيل خروج "${item.name}" واتنقل للسجل',
      action: SnackBarAction(
        label: 'تراجع',
        onPressed: () => store.undoCheckOut([item.id]),
      ),
    );
  }

  Future<void> _checkOutAll(BuildContext context) async {
    final store = AppScope.of(context).store;
    final ok = await confirm(
      context,
      title: 'خروج الكل',
      message: 'هتسجل خروج ${items.length} عنصر دلوقتي (${Fmt.time(DateTime.now())}). تكمل؟',
      ok: 'خروج الكل',
    );
    if (!ok) return;
    final ids = await store.checkOutAll();
    if (!context.mounted) return;
    showSnack(
      context,
      'تم تسجيل خروج ${ids.length} عنصر',
      action: SnackBarAction(
          label: 'تراجع', onPressed: () => store.undoCheckOut(ids)),
    );
  }

  Future<void> _checkOutAt(BuildContext context, Item item) async {
    final store = AppScope.of(context).store;
    final d = await pickDateTime(context, DateTime.now());
    if (d == null) return;
    if (d.isBefore(item.entryAt)) {
      if (context.mounted) {
        showSnack(context, 'وقت الخروج لازم يكون بعد وقت الدخول', error: true);
      }
      return;
    }
    await store.checkOut(item.id, at: d);
  }

  Future<void> _delete(BuildContext context, Item item) async {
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

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.backpack_outlined,
        title: 'مفيش متعلقات مسجلة جوه دلوقتي',
        subtitle: 'اضغط "تسجيل دخول متعلقات" وانت داخل من البوابة',
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final totalQty = items.fold<int>(0, (s, i) => s + i.quantity);
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 96),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'معاك $totalQty ${totalQty == 1 ? 'حاجة' : 'حاجات'} جوه',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (items.length > 1)
                TextButton.icon(
                  onPressed: () => _checkOutAll(context),
                  icon: const Icon(Icons.done_all),
                  label: const Text('خروج الكل'),
                ),
            ],
          ),
        ),
        for (final item in items)
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => showItemForm(context, item: item),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
                child: Row(
                  children: [
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (v) {
                        switch (v) {
                          case 'edit':
                            showItemForm(context, item: item);
                          case 'exitAt':
                            _checkOutAt(context, item);
                          case 'delete':
                            _delete(context, item);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                                leading: Icon(Icons.edit_outlined),
                                title: Text('تعديل'))),
                        PopupMenuItem(
                            value: 'exitAt',
                            child: ListTile(
                                leading: Icon(Icons.schedule),
                                title: Text('خروج بوقت معين'))),
                        PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                                leading: Icon(Icons.delete_outline),
                                title: Text('حذف'))),
                      ],
                    ),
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
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.login_rounded,
                                  size: 16, color: scheme.primary),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'دخل ${Fmt.dayLabel(item.entryAt)} ${Fmt.time(item.entryAt)}',
                                  style: TextStyle(
                                      color: scheme.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ),
                          if (item.notes.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(item.notes,
                                style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 13)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => _checkOut(context, item),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('خروج'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
