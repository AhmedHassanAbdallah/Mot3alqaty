import 'package:material_ui/material_ui.dart';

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

/// دايرة ملونة فيها أيقونة الحاجة.
class ItemAvatar extends StatelessWidget {
  const ItemAvatar({super.key, required this.name, this.size = 48});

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
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Icon(v.icon,
          size: size * .52,
          color: dark ? Color.lerp(v.color, Colors.white, .35) : v.color),
    );
  }
}
