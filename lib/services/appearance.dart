import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppFont {
  plex('IBMPlexSansArabic', 'IBM Plex (افتراضي)'),
  tajawal('Tajawal', 'تجوال'),
  system(null, 'خط الموبايل');

  const AppFont(this.family, this.label);

  final String? family;
  final String label;
}

enum TextSize {
  small(0.9, 'صغير'),
  normal(1.0, 'عادي'),
  large(1.1, 'كبير');

  const TextSize(this.scale, this.label);

  final double scale;
  final String label;
}

/// إعدادات شكل التطبيق (الخط وحجم الكلام).
class Appearance extends ChangeNotifier {
  Appearance(this._prefs);

  static const _kFont = 'font';
  static const _kSize = 'text_size';

  final SharedPreferences _prefs;

  AppFont get font => AppFont.values.firstWhere(
        (f) => f.name == _prefs.getString(_kFont),
        orElse: () => AppFont.plex,
      );

  TextSize get size => TextSize.values.firstWhere(
        (s) => s.name == _prefs.getString(_kSize),
        orElse: () => TextSize.normal,
      );

  Future<void> setFont(AppFont f) async {
    await _prefs.setString(_kFont, f.name);
    notifyListeners();
  }

  Future<void> setSize(TextSize s) async {
    await _prefs.setString(_kSize, s.name);
    notifyListeners();
  }
}
