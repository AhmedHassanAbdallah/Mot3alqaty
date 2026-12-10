/// إعدادات التطبيق.
///
/// [webClientId] هو "Client ID" بتاع عميل OAuth من نوع *Web application*
/// اللي بتعمله في Google Cloud Console (شوف README).
/// ممكن تكتبه هنا مباشرة، أو تمرره وقت البناء:
///   flutter build apk --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
class AppConfig {
  static const String _fromEnv = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// اكتب الـ Web Client ID هنا لو مش هتمرره وقت البناء.
  static const String _hardcoded =
      '603520026566-ovqv708im14mi9ncaqko2n4uq5ctoec3.apps.googleusercontent.com';

  static String get webClientId => _fromEnv.isNotEmpty ? _fromEnv : _hardcoded;

  static const String appName = 'متعلقاتي';

  /// اسم ملف النسخة الاحتياطية على Google Drive.
  static const String backupFileName = 'Mot3alqaty_backup.json';
}
