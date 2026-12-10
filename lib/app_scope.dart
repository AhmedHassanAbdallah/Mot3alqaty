import 'package:material_ui/material_ui.dart';

import 'services/account_service.dart';
import 'services/appearance.dart';
import 'services/photo_store.dart';
import 'services/items_store.dart';

/// بيوصل المخزن وخدمة الحساب لكل الشاشات.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.store,
    required this.account,
    required this.photos,
    required this.appearance,
    required super.child,
  });

  final ItemsStore store;
  final AccountService account;
  final PhotoStore photos;
  final Appearance appearance;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      store != oldWidget.store || account != oldWidget.account;
}
