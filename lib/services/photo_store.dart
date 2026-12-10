import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// بيحفظ صور الحاجات في فولدر جوه التطبيق.
class PhotoStore {
  PhotoStore._(this._dir);

  final Directory? _dir;

  static const _uuid = Uuid();

  static Future<PhotoStore> open() async {
    if (kIsWeb) return PhotoStore._(null);
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/photos');
      await dir.create(recursive: true);
      return PhotoStore._(dir);
    } catch (e) {
      debugPrint('Photos unavailable: $e');
      return PhotoStore._(null);
    }
  }

  bool get supported => _dir != null;

  File? file(String? id) {
    if (id == null || _dir == null) return null;
    final f = File('${_dir.path}/$id');
    return f.existsSync() ? f : null;
  }

  bool has(String id) => file(id) != null;

  /// يفتح الكاميرا أو المعرض، ويرجع اسم الصورة اللي اتحفظت.
  Future<String?> pick(ImageSource source) async {
    if (_dir == null) return null;
    final x = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 72,
    );
    if (x == null) return null;
    final id = '${_uuid.v4()}.jpg';
    await File(x.path).copy('${_dir.path}/$id');
    return id;
  }

  Future<void> write(String id, List<int> bytes) async {
    if (_dir == null) return;
    await File('${_dir.path}/$id').writeAsBytes(bytes, flush: true);
  }

  Future<List<int>?> read(String id) async => file(id)?.readAsBytes();

  /// يمسح الصور اللي مفيش حاجة بتستخدمها.
  Future<void> cleanUp(Set<String> used) async {
    final dir = _dir;
    if (dir == null) return;
    try {
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.last;
        if (f is File && !used.contains(name)) await f.delete();
      }
    } catch (e) {
      debugPrint('Photo cleanup failed: $e');
    }
  }
}
