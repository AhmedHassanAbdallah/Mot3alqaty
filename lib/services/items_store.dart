import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/item.dart';

/// بيحفظ المتعلقات على الجهاز، وبيبلّغ الشاشات بأي تغيير.
class ItemsStore extends ChangeNotifier {
  ItemsStore(this._prefs) {
    _load();
  }

  static const _key = 'items_v1';
  static const _uuid = Uuid();

  final SharedPreferences _prefs;
  final List<Item> _items = [];

  /// بيتنادي بعد كل تعديل (بيستخدمه النسخ الاحتياطي التلقائي).
  VoidCallback? onChanged;

  /// المتعلقات اللي لسه جوه، الأحدث دخولاً الأول.
  List<Item> get inside =>
      _items.where((i) => i.isInside).toList()
        ..sort((a, b) => b.entryAt.compareTo(a.entryAt));

  /// سجل المتعلقات اللي خرجت، الأحدث خروجاً الأول.
  List<Item> get history =>
      _items.where((i) => !i.isInside).toList()
        ..sort((a, b) => b.exitAt!.compareTo(a.exitAt!));

  List<Item> get all => List.unmodifiable(_items);

  /// عدد الحاجات اللي خرجت النهارده.
  int get exitedToday {
    final now = DateTime.now();
    return _items.where((i) {
      final e = i.exitAt;
      return e != null &&
          e.year == now.year &&
          e.month == now.month &&
          e.day == now.day;
    }).length;
  }

  bool get isEmpty => _items.isEmpty;

  /// أسماء المتعلقات اللي اتسجلت قبل كده، الأكثر استخداماً الأول.
  List<String> get frequentNames {
    final counts = <String, int>{};
    for (final i in _items) {
      final n = i.name.trim();
      if (n.isEmpty) continue;
      counts[n] = (counts[n] ?? 0) + 1;
    }
    final names = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return names;
  }

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _items
        ..clear()
        ..addAll(list.map((e) => Item.fromJson(e as Map<String, dynamic>)));
    } catch (e) {
      debugPrint('Failed to load items: $e');
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(_items.map((e) => e.toJson()).toList()));
    notifyListeners();
    onChanged?.call();
  }

  /// آخر صورة اتحطت لحاجة بنفس الاسم (عشان تتحط لوحدها المرة الجاية).
  String? latestPhotoFor(String name) {
    final n = name.trim();
    Item? best;
    for (final i in _items) {
      if (i.photo == null || i.name.trim() != n) continue;
      if (best == null || i.entryAt.isAfter(best.entryAt)) best = i;
    }
    return best?.photo;
  }

  /// كل الصور المستخدمة.
  Set<String> get usedPhotos =>
      {for (final i in _items) if (i.photo != null) i.photo!};

  Future<Item> add({
    required String name,
    int quantity = 1,
    String notes = '',
    DateTime? entryAt,
    String? photo,
  }) async {
    final item = Item(
      id: _uuid.v4(),
      name: name.trim(),
      quantity: quantity < 1 ? 1 : quantity,
      notes: notes.trim(),
      entryAt: entryAt ?? DateTime.now(),
      photo: photo ?? latestPhotoFor(name),
    );
    _items.add(item);
    await _save();
    return item;
  }

  /// تسجيل دخول كذا حاجة مرة واحدة بنفس الوقت.
  Future<List<Item>> addMany(List<String> names, {DateTime? entryAt}) async {
    final when = entryAt ?? DateTime.now();
    final added = <Item>[];
    for (final n in names) {
      if (n.trim().isEmpty) continue;
      final item = Item(
          id: _uuid.v4(),
          name: n.trim(),
          entryAt: when,
          photo: latestPhotoFor(n));
      _items.add(item);
      added.add(item);
    }
    await _save();
    return added;
  }

  Future<void> deleteMany(Iterable<String> ids) async {
    final set = ids.toSet();
    _items.removeWhere((i) => set.contains(i.id));
    await _save();
  }

  Future<void> update(Item updated) async {
    final idx = _items.indexWhere((i) => i.id == updated.id);
    if (idx == -1) return;
    _items[idx] = updated;
    await _save();
  }

  /// تسجيل خروج عنصر: بيتشال من القايمة ويتنقل للسجل.
  Future<void> checkOut(String id, {DateTime? at}) async {
    final item = _items.firstWhere((i) => i.id == id);
    item.exitAt = at ?? DateTime.now();
    await _save();
  }

  /// تسجيل خروج كل المتعلقات اللي جوه مرة واحدة.
  Future<List<String>> checkOutAll({DateTime? at}) async {
    final when = at ?? DateTime.now();
    final ids = <String>[];
    for (final i in _items.where((i) => i.isInside)) {
      i.exitAt = when;
      ids.add(i.id);
    }
    await _save();
    return ids;
  }

  /// تراجع عن الخروج (يرجع العنصر للقايمة الحالية).
  Future<void> undoCheckOut(Iterable<String> ids) async {
    final set = ids.toSet();
    for (final i in _items.where((i) => set.contains(i.id))) {
      i.exitAt = null;
    }
    await _save();
  }

  /// يسجل دخول جديد لنفس العنصر (من السجل) بتاريخ النهارده.
  Future<Item> reEnter(Item from) => add(
      name: from.name,
      quantity: from.quantity,
      notes: from.notes,
      photo: from.photo);

  /// يحط صورة لحاجة. لو [applyToSameName] يحطها لكل الحاجات اللي جوه بنفس الاسم.
  Future<void> setPhoto(Item item, String? photo,
      {bool applyToSameName = true}) async {
    for (final i in _items) {
      if (i.id == item.id ||
          (applyToSameName && i.isInside && i.name.trim() == item.name.trim())) {
        i.photo = photo;
      }
    }
    await _save();
  }

  Future<Item?> delete(String id) async {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx == -1) return null;
    final removed = _items.removeAt(idx);
    await _save();
    return removed;
  }

  Future<void> restoreItem(Item item) async {
    _items.add(item);
    await _save();
  }

  /// إعادة رسم الشاشات (مثلاً بعد ما الصور تنزل).
  void refresh() => notifyListeners();

  // ---------- النسخ الاحتياطي ----------

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
        'app': 'mot3alqaty',
        'version': 1,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'items': _items.map((e) => e.toJson()).toList(),
      });

  /// بيقرا ملف نسخة احتياطية ويرجع المتعلقات اللي فيه.
  static List<Item> parseBackup(String json) {
    final data = jsonDecode(json);
    final list = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const [])
        : data as List<dynamic>;
    return list.map((e) => Item.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// بيستبدل كل البيانات اللي على الجهاز بالنسخة الاحتياطية.
  Future<void> replaceAll(List<Item> items, {bool notifyBackup = false}) async {
    _items
      ..clear()
      ..addAll(items);
    await _prefs.setString(
        _key, jsonEncode(_items.map((e) => e.toJson()).toList()));
    notifyListeners();
    if (notifyBackup) onChanged?.call();
  }
}
