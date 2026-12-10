import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import 'common.dart';

/// أيقونة ولون لكل حاجة حسب اسمها، عشان القايمة تبقى أسهل في القراية.
class ItemVisual {
  const ItemVisual(this.icon, this.color);

  final IconData icon;
  final Color color;

  static const _palette = [
    Color(0xFF1F4FB8),
    Color(0xFF0E9AA7),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
    Color(0xFF0E9F6E),
    Color(0xFFCA8A04),
    Color(0xFF0369A1),
  ];

  static const _rules = <(List<String>, IconData)>[
    (['لابتوب', 'لاب توب', 'لاب', 'laptop', 'كمبيوتر', 'ماك'], Icons.laptop_mac_rounded),
    (['تابلت', 'ايباد', 'آيباد', 'tablet', 'ipad'], Icons.tablet_mac_rounded),
    (['موبايل', 'تليفون', 'تلفون', 'فون', 'جوال', 'phone', 'ايفون'], Icons.smartphone_rounded),
    (['شاحن', 'charger', 'كابل', 'وصلة', 'سلك'], Icons.power_rounded),
    (['باور', 'power', 'بطارية'], Icons.battery_charging_full_rounded),
    (['سماعة', 'سماعات', 'ايربودز', 'هيدفون', 'headphone', 'airpods'], Icons.headphones_rounded),
    (['شنطة', 'شنطه', 'حقيبة', 'باك', 'bag'], Icons.backpack_rounded),
    (['مفتاح', 'مفاتيح', 'key'], Icons.key_rounded),
    (['محفظة', 'محفظه', 'wallet', 'فلوس'], Icons.account_balance_wallet_rounded),
    (['ساعة', 'ساعه', 'watch'], Icons.watch_rounded),
    (['نضارة', 'نظارة', 'نضاره', 'نظاره', 'glasses'], Icons.visibility_rounded),
    (['كاميرا', 'camera'], Icons.photo_camera_rounded),
    (['فلاشة', 'فلاشه', 'usb', 'هارد', 'ميموري', 'كارت'], Icons.usb_rounded),
    (['ماوس', 'mouse'], Icons.mouse_rounded),
    (['كيبورد', 'keyboard'], Icons.keyboard_rounded),
    (['كتاب', 'كشكول', 'دفتر', 'ورق', 'ملف', 'book'], Icons.menu_book_rounded),
    (['زمزمية', 'مياه', 'ميه', 'زجاجة', 'كوباية', 'مج', 'ترمس'], Icons.local_drink_rounded),
    (['أكل', 'اكل', 'لانش', 'سندوتش', 'food'], Icons.lunch_dining_rounded),
    (['جاكيت', 'جاكت', 'هدوم', 'لبس', 'قميص', 'جاكتة'], Icons.checkroom_rounded),
    (['شمسية', 'مظلة'], Icons.beach_access_rounded),
    (['عربية', 'عربيه', 'موتوسيكل', 'عجلة', 'car'], Icons.directions_car_rounded),
    (['عدة', 'عده', 'أدوات', 'ادوات', 'شنيور', 'مفك', 'tool'], Icons.handyman_rounded),
    (['دوا', 'دواء', 'علاج'], Icons.medication_rounded),
    (['بطاقة', 'كارنيه', 'id', 'رخصة'], Icons.badge_rounded),
  ];

  static ItemVisual of(String name) {
    final n = name.trim().toLowerCase();
    var icon = Icons.inventory_2_rounded;
    for (final (words, i) in _rules) {
      if (words.any(n.contains)) {
        icon = i;
        break;
      }
    }
    var hash = 0;
    for (final c in n.runes) {
      hash = (hash * 31 + c) & 0x7fffffff;
    }
    return ItemVisual(icon, _palette[hash % _palette.length]);
  }
}

/// صورة الحاجة لو موجودة، وإلا أيقونة ملونة حسب اسمها.
class ItemAvatar extends StatelessWidget {
  const ItemAvatar(
      {super.key, required this.name, this.photo, this.size = 48, this.onTap});

  final String name;
  final String? photo;
  final double size;

  /// لو null والصورة موجودة، الضغط بيفتح الصورة كبيرة.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final file = AppScope.of(context).photos.file(photo);
    final radius = BorderRadius.circular(size * .3);
    if (file != null) {
      return GestureDetector(
        onTap: onTap ?? () => showPhoto(context, file, name),
        child: Hero(
          tag: 'photo-${file.path}-${identityHashCode(this)}',
          child: ClipRRect(
            borderRadius: radius,
            child: Image.file(
              file,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _IconAvatar(name: name, size: size),
            ),
          ),
        ),
      );
    }
    final icon = _IconAvatar(name: name, size: size);
    return onTap == null ? icon : GestureDetector(onTap: onTap, child: icon);
  }
}

class _IconAvatar extends StatelessWidget {
  const _IconAvatar({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final v = ItemVisual.of(name);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: v.color.withValues(alpha: dark ? .25 : .12),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(v.icon,
          size: size * .52,
          color: dark ? Color.lerp(v.color, Colors.white, .35) : v.color),
    );
  }
}

/// عرض الصورة بالحجم الكامل مع إمكانية التكبير.
Future<void> showPhoto(BuildContext context, File file, String title) {
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.black87,
    barrierDismissible: true,
    pageBuilder: (ctx, _, _) => Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Center(
          child: InteractiveViewer(
            maxScale: 5,
            child: Image.file(file, fit: BoxFit.contain),
          ),
        ),
      ),
    ),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  ));
}

/// إضافة/تغيير/شيل صورة الحاجة.
Future<void> editItemPhoto(BuildContext context, Item item) async {
  final scope = AppScope.of(context);
  if (!scope.photos.supported) return;
  final hasPhoto = scope.photos.file(item.photo) != null;
  final choice = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(hasPhoto ? 'صورة "${item.name}"' : 'إضافة صورة لـ "${item.name}"',
              style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded),
            title: const Text('صوّر بالكاميرا'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded),
            title: const Text('اختار من المعرض'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          if (hasPhoto)
            ListTile(
              leading: Icon(Icons.hide_image_outlined,
                  color: Theme.of(ctx).colorScheme.error),
              title: Text('شيل الصورة',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
        ],
      ),
    ),
  );
  if (choice == null) return;
  if (choice == 'remove') {
    await scope.store.setPhoto(item, null);
    return;
  }
  try {
    final id = await scope.photos.pick(
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
    if (id != null) await scope.store.setPhoto(item, id);
  } catch (e) {
    if (context.mounted) showSnack(context, 'معرفتش أجيب الصورة: $e', error: true);
  }
}
