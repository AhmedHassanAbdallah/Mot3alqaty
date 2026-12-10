import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../services/account_service.dart';
import '../widgets/common.dart';
import 'account_page.dart';
import 'history_page.dart';
import 'inside_page.dart';
import 'quick_add_sheet.dart';

/// الهيكل الرئيسي: شريط تنقل تحت بـ 3 صفحات.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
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

  @override
  void dispose() {
    _account?.removeListener(_maybeOfferRestore);
    super.dispose();
  }

  /// بعد أول تسجيل دخول: لو الموبايل فاضي ولقينا نسخة على الدرايف نعرض نرجعها.
  void _maybeOfferRestore() {
    final account = _account;
    if (!mounted || account == null || !account.pendingRestoreOffer) return;
    account.pendingRestoreOffer = false;
    offerRestore(context, onlyIfEmpty: true);
  }

  void _go(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.store, scope.account]),
      builder: (context, _) {
        final insideCount = scope.store.inside.length;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            body: IndexedStack(
              index: _tab,
              children: [
                InsidePage(onOpenAccount: () => _go(2)),
                const HistoryPage(),
                const AccountPage(),
              ],
            ),
            floatingActionButton: AnimatedScale(
              scale: _tab == 0 ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: FloatingActionButton.extended(
                onPressed: () => showQuickAdd(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('تسجيل دخول'),
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _go,
              destinations: [
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: insideCount > 0,
                    label: Text('$insideCount'),
                    child: const Icon(Icons.backpack_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: insideCount > 0,
                    label: Text('$insideCount'),
                    child: const Icon(Icons.backpack_rounded),
                  ),
                  label: 'معايا',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.history_rounded),
                  selectedIcon: Icon(Icons.history_toggle_off_rounded),
                  label: 'السجل',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.account_circle_outlined),
                  selectedIcon: Icon(Icons.account_circle_rounded),
                  label: 'حسابي',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
