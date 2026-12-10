import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/item.dart';
import 'items_store.dart';
import 'photo_store.dart';

/// صلاحية Drive: التطبيق يشوف بس الملفات اللي هو عملها.
const List<String> driveScopes = [drive.DriveApi.driveFileScope];

enum BackupStatus { idle, working, ok, failed }

/// بيدير تسجيل الدخول بحساب جوجل والنسخ الاحتياطي على Google Drive.
class AccountService extends ChangeNotifier {
  AccountService(this._prefs, this._store, this._photos) {
    _store.onChanged = _scheduleAutoBackup;
  }

  static const _kSkipped = 'login_skipped';
  static const _kAutoBackup = 'auto_backup';
  static const _kLastBackup = 'last_backup_at';

  final SharedPreferences _prefs;
  final ItemsStore _store;
  final PhotoStore _photos;
  final GoogleSignIn _signIn = GoogleSignIn.instance;

  GoogleSignInAccount? _user;
  bool _initialized = false;
  String? _initError;
  Timer? _debounce;

  BackupStatus backupStatus = BackupStatus.idle;

  /// بيتعلم عليه بعد تسجيل الدخول، عشان الشاشة الرئيسية تعرض استرجاع النسخة.
  bool pendingRestoreOffer = false;
  String? lastError;

  GoogleSignInAccount? get user => _user;
  bool get isSignedIn => _user != null;
  bool get initialized => _initialized;
  String? get initError => _initError;

  bool get loginSkipped => _prefs.getBool(_kSkipped) ?? false;
  bool get autoBackup => _prefs.getBool(_kAutoBackup) ?? true;

  DateTime? get lastBackupAt {
    final s = _prefs.getString(_kLastBackup);
    return s == null ? null : DateTime.tryParse(s)?.toLocal();
  }

  Future<void> init() async {
    try {
      final clientId = AppConfig.webClientId;
      await _signIn.initialize(
        serverClientId: clientId.isEmpty ? null : clientId,
      );
      _signIn.authenticationEvents.listen((event) {
        switch (event) {
          case GoogleSignInAuthenticationEventSignIn():
            _user = event.user;
          case GoogleSignInAuthenticationEventSignOut():
            _user = null;
        }
        notifyListeners();
      }, onError: (Object e) {
        debugPrint('Auth event error: $e');
      });
      final future = _signIn.attemptLightweightAuthentication();
      if (future != null) {
        _user = await future.timeout(const Duration(seconds: 8),
            onTimeout: () => null);
      }
    } catch (e) {
      _initError = e.toString();
      debugPrint('GoogleSignIn init failed: $e');
    }
    _initialized = true;
    notifyListeners();
  }

  /// تسجيل الدخول + طلب صلاحية Drive. لازم يتنادي من ضغطة زرار.
  Future<void> signIn() async {
    if (!_signIn.supportsAuthenticate()) {
      throw Exception('تسجيل الدخول غير مدعوم على المنصة دي');
    }
    final account = await _signIn.authenticate(scopeHint: driveScopes);
    // نطلب صلاحية Drive من دلوقتي عشان النسخ التلقائي يشتغل بعد كده.
    try {
      await account.authorizationClient.authorizeScopes(driveScopes);
    } catch (e) {
      debugPrint('Drive authorization declined: $e');
    }
    _user = account;
    pendingRestoreOffer = true;
    await _prefs.setBool(_kSkipped, false);
    notifyListeners();
  }

  Future<void> skipLogin() async {
    await _prefs.setBool(_kSkipped, true);
    notifyListeners();
  }

  Future<void> signOut() async {
    await _signIn.signOut();
    _user = null;
    await _prefs.setBool(_kSkipped, false);
    notifyListeners();
  }

  Future<void> setAutoBackup(bool v) async {
    await _prefs.setBool(_kAutoBackup, v);
    notifyListeners();
    if (v) _scheduleAutoBackup();
  }

  // ---------------- Google Drive ----------------

  Future<drive.DriveApi?> _api({required bool interactive}) async {
    final user = _user;
    if (user == null) return null;
    final headers = await user.authorizationClient
        .authorizationHeaders(driveScopes, promptIfNecessary: interactive);
    if (headers == null) return null;
    return drive.DriveApi(_AuthClient(headers));
  }

  Future<T> _withApi<T>(
    Future<T> Function(drive.DriveApi api) run, {
    required bool interactive,
  }) async {
    var api = await _api(interactive: interactive);
    if (api == null) {
      throw Exception('محتاج تسجّل دخول بحساب جوجل وتسمح بالوصول للدرايف');
    }
    try {
      return await run(api);
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status != 401) rethrow;
      // التوكن انتهى: نمسحه ونجرب تاني مرة واحدة.
      final authz = await _user!.authorizationClient
          .authorizationForScopes(driveScopes);
      if (authz != null) {
        await _user!.authorizationClient
            .clearAuthorizationToken(accessToken: authz.accessToken);
      }
      api = await _api(interactive: interactive);
      if (api == null) rethrow;
      return run(api);
    }
  }

  Future<drive.File?> _findBackup(drive.DriveApi api) async {
    final res = await api.files.list(
      q: "name = '${AppConfig.backupFileName}' and trashed = false",
      spaces: 'drive',
      orderBy: 'modifiedTime desc',
      $fields: 'files(id, name, modifiedTime, size)',
      pageSize: 1,
    );
    final files = res.files ?? const [];
    return files.isEmpty ? null : files.first;
  }

  /// يرفع نسخة من كل البيانات للدرايف (بيستبدل النسخة القديمة).
  Future<void> backupNow({bool interactive = true}) async {
    _debounce?.cancel();
    backupStatus = BackupStatus.working;
    lastError = null;
    notifyListeners();
    try {
      await _withApi((api) async {
        final bytes = utf8.encode(_store.exportJson());
        final media = drive.Media(
          Stream<List<int>>.value(bytes),
          bytes.length,
          contentType: 'application/json',
        );
        final existing = await _findBackup(api);
        if (existing?.id != null) {
          await api.files.update(drive.File(), existing!.id!,
              uploadMedia: media);
        } else {
          await api.files.create(
            drive.File()
              ..name = AppConfig.backupFileName
              ..mimeType = 'application/json'
              ..description = 'نسخة احتياطية من تطبيق متعلقاتي',
            uploadMedia: media,
          );
        }
        await _uploadPhotos(api);
      }, interactive: interactive);
      await _prefs.setString(
          _kLastBackup, DateTime.now().toUtc().toIso8601String());
      backupStatus = BackupStatus.ok;
    } catch (e) {
      backupStatus = BackupStatus.failed;
      lastError = e.toString();
      notifyListeners();
      rethrow;
    }
    notifyListeners();
  }

  /// بيجيب معلومات آخر نسخة احتياطية على الدرايف (لو موجودة).
  Future<DateTime?> remoteBackupTime({bool interactive = true}) =>
      _withApi((api) async {
        final f = await _findBackup(api);
        return f?.modifiedTime?.toLocal();
      }, interactive: interactive);

  /// بينزّل النسخة الاحتياطية ويستبدل بيها البيانات اللي على الجهاز.
  /// بيرجع عدد العناصر اللي اترجعت، أو null لو مفيش نسخة.
  Future<int?> restore({bool interactive = true}) async {
    return _withApi<int?>((api) async {
      final f = await _findBackup(api);
      if (f?.id == null) return null;
      final json = utf8.decode(await _download(api, f!.id!));
      final items = ItemsStore.parseBackup(json);
      await _store.replaceAll(items);
      try {
        await _downloadPhotos(api, items);
        _store.refresh();
      } catch (e) {
        debugPrint('Photo restore failed: $e');
      }
      return items.length;
    }, interactive: interactive);
  }

  // ---------------- الصور على Drive ----------------

  static const _photoKind = 'mot3alqaty_photo';
  static const _folderKind = 'mot3alqaty_folder';

  Future<List<int>> _download(drive.DriveApi api, String fileId) async {
    final media = await api.files.get(fileId,
        downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
    final bytes = <int>[];
    await for (final c in media.stream) {
      bytes.addAll(c);
    }
    return bytes;
  }

  /// اسم الصورة ← رقم الملف على الدرايف.
  Future<Map<String, String>> _remotePhotos(drive.DriveApi api) async {
    final result = <String, String>{};
    String? token;
    do {
      final res = await api.files.list(
        q: "appProperties has { key='kind' and value='$_photoKind' } and trashed = false",
        spaces: 'drive',
        $fields: 'nextPageToken, files(id, name)',
        pageSize: 1000,
        pageToken: token,
      );
      for (final f in res.files ?? const <drive.File>[]) {
        if (f.name != null && f.id != null) result[f.name!] = f.id!;
      }
      token = res.nextPageToken;
    } while (token != null);
    return result;
  }

  Future<String> _photosFolder(drive.DriveApi api) async {
    final res = await api.files.list(
      q: "appProperties has { key='kind' and value='$_folderKind' } and trashed = false",
      spaces: 'drive',
      $fields: 'files(id)',
      pageSize: 1,
    );
    final existing = res.files ?? const <drive.File>[];
    if (existing.isNotEmpty && existing.first.id != null) {
      return existing.first.id!;
    }
    final folder = await api.files.create(drive.File()
      ..name = 'Mot3alqaty Photos'
      ..mimeType = 'application/vnd.google-apps.folder'
      ..appProperties = {'kind': _folderKind});
    return folder.id!;
  }

  Future<void> _uploadPhotos(drive.DriveApi api) async {
    final local = _store.usedPhotos.where(_photos.has).toList();
    if (local.isEmpty) return;
    final remote = await _remotePhotos(api);
    final missing = local.where((p) => !remote.containsKey(p)).toList();
    if (missing.isEmpty) return;
    final folder = await _photosFolder(api);
    for (final id in missing) {
      final bytes = await _photos.read(id);
      if (bytes == null) continue;
      await api.files.create(
        drive.File()
          ..name = id
          ..parents = [folder]
          ..mimeType = 'image/jpeg'
          ..appProperties = {'kind': _photoKind},
        uploadMedia: drive.Media(Stream<List<int>>.value(bytes), bytes.length,
            contentType: 'image/jpeg'),
      );
    }
  }

  Future<void> _downloadPhotos(drive.DriveApi api, List<Item> items) async {
    final needed = {
      for (final i in items)
        if (i.photo != null && !_photos.has(i.photo!)) i.photo!,
    };
    if (needed.isEmpty) return;
    final remote = await _remotePhotos(api);
    for (final id in needed) {
      final fileId = remote[id];
      if (fileId == null) continue;
      await _photos.write(id, await _download(api, fileId));
    }
  }

  void _scheduleAutoBackup() {
    if (!isSignedIn || !autoBackup) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () async {
      try {
        await backupNow(interactive: false);
      } catch (e) {
        debugPrint('Auto backup failed: $e');
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// http client بيضيف هيدر التوثيق لكل طلب.
class _AuthClient extends http.BaseClient {
  _AuthClient(this._headers);

  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}
