import 'package:economat/api/api_service.dart';

/// `photo_url` can be a full URL or a relative path returned by
/// Django (e.g., /media/avatars/...). In the latter case, prefix it with `baseUrl`.
String absoluteMediaUrl(String url) => url.startsWith('http') ? url : '${ApiService.baseUrl}$url';