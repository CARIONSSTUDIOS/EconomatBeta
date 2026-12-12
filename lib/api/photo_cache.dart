import 'package:economat/api/api_service.dart';
import 'package:flutter/foundation.dart';

/// Avatars, kept in memory by account and `photo_etag`: a photo is downloaded
/// again only when it changes. The same bytes instance also lets Flutter reuse
/// the decoded image, so nothing blinks on a rebuild.
class PhotoCache {
  static const _limit = 100;
  static final _loaded = <String, Uint8List>{};
  static final _loading = <String, Future<Uint8List?>>{};

  static String _key(int userId, String etag) => '$userId:$etag';

  /// Already here, without waiting.
  static Uint8List? peek(int userId, String etag) => _loaded[_key(userId, etag)];

  static Future<Uint8List?> load(int userId, String etag) {
    final key = _key(userId, etag);
    return _loading.putIfAbsent(key, () async {
      try {
        final bytes = await ApiService.getPhoto(userId);
        _store(key, bytes);
        return bytes;
      } catch (_) {
        _loading.remove(key); // tried again at the next rebuild
        return null;
      }
    });
  }

  /// The photo just uploaded: no need to download it.
  static void put(int userId, String etag, Uint8List bytes) {
    final key = _key(userId, etag);
    _store(key, bytes);
    _loading[key] = SynchronousFuture(bytes);
  }

  static void _store(String key, Uint8List bytes) {
    if (_loaded.length >= _limit) clear();
    _loaded[key] = bytes;
  }

  /// At logout: the next person doesn't get the previous one's pictures.
  static void clear() {
    _loaded.clear();
    _loading.clear();
  }
}