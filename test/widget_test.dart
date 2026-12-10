import 'package:flutter_test/flutter_test.dart';
import 'package:mot3alqaty/models/item.dart';
import 'package:mot3alqaty/services/account_service.dart';
import 'package:mot3alqaty/services/items_store.dart';
import 'package:mot3alqaty/services/photo_store.dart';
import 'package:mot3alqaty/widgets/fmt.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('ar'));

  Future<ItemsStore> newStore() async {
    SharedPreferences.setMockInitialValues({});
    return ItemsStore(await SharedPreferences.getInstance());
  }

  test('check-out moves item from inside list to history', () async {
    final store = await newStore();
    final laptop = await store.add(name: 'لابتوب');
    await store.add(name: 'شاحن', quantity: 2);
    expect(store.inside.length, 2);
    expect(store.history, isEmpty);

    await store.checkOut(laptop.id);
    expect(store.inside.map((e) => e.name), ['شاحن']);
    expect(store.history.single.name, 'لابتوب');
    expect(store.history.single.exitAt, isNotNull);
    expect(store.history.single.entryAt, laptop.entryAt);

    await store.undoCheckOut([laptop.id]);
    expect(store.inside.length, 2);
  });

  test('check-out all and re-enter', () async {
    final store = await newStore();
    await store.add(name: 'شنطة');
    await store.add(name: 'سماعة');
    final ids = await store.checkOutAll();
    expect(ids.length, 2);
    expect(store.inside, isEmpty);
    await store.reEnter(store.history.first);
    expect(store.inside.length, 1);
    expect(store.history.length, 2);
  });

  test('data persists and backup JSON round-trips', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ItemsStore(prefs);
    final a = await store.add(name: 'لابتوب', notes: 'Dell');
    await store.checkOut(a.id);
    await store.add(name: 'شاحن');

    final reloaded = ItemsStore(prefs);
    expect(reloaded.all.length, 2);

    final parsed = ItemsStore.parseBackup(store.exportJson());
    expect(parsed.length, 2);
    final laptop = parsed.firstWhere((e) => e.name == 'لابتوب');
    expect(laptop.notes, 'Dell');
    expect(laptop.exitAt, isNotNull);

    final other = await newStore();
    await other.replaceAll(parsed);
    expect(other.history.single.name, 'لابتوب');
    expect(other.inside.single.name, 'شاحن');
  });

  test('item json keeps dates', () {
    final i = Item(
        id: 'x',
        name: 'n',
        entryAt: DateTime(2026, 12, 10, 9, 30),
        exitAt: DateTime(2026, 12, 10, 17, 5));
    final back = Item.fromJson(i.toJson());
    expect(back.entryAt, i.entryAt);
    expect(back.exitAt, i.exitAt);
  });

  test('arabic duration formatting', () {
    expect(Fmt.duration(const Duration(hours: 7, minutes: 35)), '7 ساعات و 35 دقيقة');
    expect(Fmt.duration(const Duration(days: 2, hours: 1)), 'يومين وساعة');
    expect(Fmt.duration(const Duration(seconds: 20)), 'أقل من دقيقة');
  });
  test('photos follow the item name and survive backup', () async {
    final store = await newStore();
    final a = await store.add(name: 'لابتوب');
    await store.setPhoto(a, 'p1.jpg');
    await store.checkOut(a.id);
    final again = await store.addMany(['لابتوب', 'شاحن']);
    expect(again.first.photo, 'p1.jpg');
    expect(again.last.photo, isNull);
    final re = await store.reEnter(store.history.first);
    expect(re.photo, 'p1.jpg');
    expect(store.usedPhotos, {'p1.jpg'});
    final parsed = ItemsStore.parseBackup(store.exportJson());
    expect(parsed.where((i) => i.photo == 'p1.jpg').length, 3);
  });
  test('saved Google account is restored instantly without signing in',
      () async {
    SharedPreferences.setMockInitialValues({
      'account_profile':
          '{"email":"me@example.com","name":"Ahmed Test","photo":null}',
    });
    final prefs = await SharedPreferences.getInstance();
    final account =
        AccountService(prefs, ItemsStore(prefs), await PhotoStore.open());
    account.init();
    expect(account.isSignedIn, isTrue);
    expect(account.user!.email, 'me@example.com');
    await account.signOut();
    expect(account.isSignedIn, isFalse);
    expect(prefs.getString('account_profile'), isNull);
  });
}
