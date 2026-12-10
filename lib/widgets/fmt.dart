import 'package:intl/intl.dart';

/// تنسيقات التاريخ والوقت بالعربي.
class Fmt {
  static final _date = DateFormat('EEEE d MMMM y', 'ar')..useNativeDigits = false;
  static final _shortDate = DateFormat('d MMM y', 'ar')..useNativeDigits = false;
  static final _time = DateFormat('h:mm a', 'ar')..useNativeDigits = false;

  static String date(DateTime d) => _date.format(d);
  static final _shortDateNoYear = DateFormat('d MMMM', 'ar')..useNativeDigits = false;

  /// التاريخ من غير السنة لو في السنة الحالية.
  static String shortDate(DateTime d) => d.year == DateTime.now().year
      ? _shortDateNoYear.format(d)
      : _shortDate.format(d);
  static String time(DateTime d) => _time.format(d);
  static String dateTime(DateTime d) => '${_shortDate.format(d)} - ${_time.format(d)}';

  /// "النهارده" / "امبارح" / التاريخ.
  static String dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'النهارده';
    if (diff == 1) return 'امبارح';
    return date(d);
  }

  /// "صباح الخير" / "مساء الخير".
  static String greeting([DateTime? at]) {
    final h = (at ?? DateTime.now()).hour;
    return h >= 4 && h < 12 ? 'صباح الخير' : 'مساء الخير';
  }

  /// "من 3 ساعات" بالنسبة لدلوقتي.
  static String since(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'لسه داخل';
    return 'من ${duration(diff)}';
  }

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// مدة بقاء العنصر جوه.
  static String duration(Duration d) {
    if (d.isNegative) return '';
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final parts = <String>[];
    if (days > 0) parts.add(_count(days, 'يوم', 'يومين', 'أيام'));
    if (hours > 0) parts.add(_count(hours, 'ساعة', 'ساعتين', 'ساعات'));
    if (days == 0 && minutes > 0) parts.add('$minutes دقيقة');
    if (parts.isEmpty) return 'أقل من دقيقة';
    // "و" بتلزق في الكلمة اللي بعدها، بس لو رقم نسيب مسافة عشان الاتجاه.
    final buf = StringBuffer(parts.first);
    for (final p in parts.skip(1)) {
      buf.write(RegExp(r'^\d').hasMatch(p) ? ' و $p' : ' و$p');
    }
    return buf.toString();
  }

  static String _count(int n, String one, String two, String few) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n <= 10) return '$n $few';
    return '$n $one';
  }
}
