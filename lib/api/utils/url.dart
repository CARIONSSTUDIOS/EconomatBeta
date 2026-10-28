import 'package:economat/api/api_service.dart';

/// `photo_url` is chosen by the user, so only our own server's files are
/// loaded: a relative path (/media/...) or a URL on the API host. Anything
/// else (an outside site that could track every viewer) returns null.
String? safeMediaUrl(String url) {
  if (url.startsWith('/')) return '${ApiService.baseUrl}$url';
  final uri = Uri.tryParse(url);
  final api = Uri.parse(ApiService.baseUrl);
  if (uri != null && uri.scheme == api.scheme && uri.host == api.host && uri.port == api.port) return url;
  return null;
}