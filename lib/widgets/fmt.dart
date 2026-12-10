import 'package:intl/intl.dart';

/// تنسيقات التاريخ والوقت بالعربي.
class Fmt {
  static final _date = DateFormat('EEEE d MMMM y', 'ar')..useNativeDigits = false;
  static final _shortDate = DateFormat('d MMM y', 'ar')..useNativeDigits = false;
  static final _time = DateFormat('h:mm a', 'ar')..useNativeDigits = false;

  static String date(DateTime d) => _date.format(d);
  static String shortDate(DateTime d) => _shortDate.format(d);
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
    return parts.join(' و');
  }

  static String _count(int n, String one, String two, String few) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n <= 10) return '$n $few';
    return '$n $one';
  }
}
