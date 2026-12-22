import 'dart:async';
import 'dart:convert';

import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appBuildName;
import 'package:http/http.dart' as http;

/// Set to the minimum version when the server answers `426 app_update_required`:
/// main.dart then shows the "update the app" screen.
final updateRequiredNotifier = ValueNotifier<String?>(null);

/// Why this server address can't be used, or null. A release build only talks
/// HTTPS: over plain HTTP, passwords and tokens travel in clear text.
ApiError? serverAddressProblem(String url, {required bool release}) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return release ? ApiError.insecureUrl : null;
  return release && uri.scheme != 'https' ? ApiError.insecureUrl : null;
}

class ApiResponse {
  const ApiResponse(this.status, this.bytes);
  final int status;
  final Uint8List bytes;

  bool get ok => status >= 200 && status < 300;

  /// The decoded body, or null for an empty or non-JSON one (proxy error page).
  Object? get decoded {
    if (bytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> get json {
    final body = decoded;
    return body is Map<String, dynamic> ? body : const {};
  }

  /// Throws the server's refusal unless the status is 2xx.
  ApiResponse orThrow([ApiError fallback = ApiError.unknown]) {
    if (ok) return this;
    throw ApiException.fromResponse(status, json, fallback: fallback);
  }
}

/// The one way requests leave the app. It adds the token and `X-App-Version`,
/// renews the token before it expires or after a 401, asks for the terms when
/// the server wants them, and ends the session only when it can't be renewed.
class ApiClient {
  /// Server address, chosen at build time:
  ///   flutter run --dart-define=API_URL=https://restaurant.kovo-app.net
  /// The default is for development only.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://172.20.10.2:8000',
  );

  /// The activation service (only used to activate a device).
  ///   --dart-define=KOVO_ACTIVATION_URL=http://127.0.0.1:8091
  static const String activationUrl = String.fromEnvironment(
    'KOVO_ACTIVATION_URL',
    defaultValue: 'https://activate.kovo-app.net',
  );

  // Replaced by tests.
  static http.Client transport = http.Client();
  static String? appVersion = appBuildName;
  static bool releaseMode = kReleaseMode;

  /// Set by main.dart: shows the terms screen. true once they are accepted.
  static Future<bool> Function()? onTermsRequired;

  static const _timeout = Duration(seconds: 10);

  /// Access tokens last 30 minutes: renewed this long before.
  static const _renewMargin = Duration(minutes: 2);

  static Future<void>? _renewing;
  static Future<void>? _sessionChange;

  /// A request that needs no account (health, login, public settings...).
  static Future<ApiResponse> anonymous(
    String method,
    String path, {
      Object? body,
      Map<String, String>? headers,
      Duration? timeout,
    }) => _once(method, path, body: body, headers: headers, timeout: timeout);
  
  /// A request to the activation service instead of the restaurant server.
  static Future<ApiResponse> activationService(String path, Object body) => _once('POST', path, body: body, server: activationUrl);


  /// Ends on the server a session already dropped by the app.
  static Future<void> closeSession(String token) async {
    await _once('POST', '/api/accounts/logout/', token: token);
  }

  /// A signed-in request. [rawBody] is JSON already written (a backup file is
  /// sent exactly as it was read).
  static Future<ApiResponse> send(
    String method,
    String path, {
      Object? body,
      String?  rawBody,
      Duration? timeout,
      bool changesSession = false,
      Map<String, String>? headers,
  }) async {
    // A password change replaces both tokens: let it finish first.
    if (!changesSession) await _sessionChange;
    var session = sessionController.value;
    if (session == null) throw const ApiException(ApiError.sessionExpired);
    if (session.expiresWithin(_renewMargin)) {
      await _renew(session.accessToken, changesSession);
    }

    Future<ApiResponse> attempt(String token) => _once(method, path, body: body, rawBody: rawBody, token: token, timeout: timeout, headers: headers);


    var token = _currentToken();
    var response = await attempt(token);
    if (response.status == 401) {
      await _renew(token, changesSession);
      token = _currentToken();
      response = await attempt(token);
      if (response.status == 401) {
        _endSession(LogoutReason.sessionExpired);
        throw const ApiException(ApiError.sessionExpired, statusCode: 401);
      }
    }
    if (response.status == 403 && response.json['code'] == 'terms_not_accepted') {
      if (await onTermsRequired?.call() ?? false) response = await attempt(_currentToken());
    }
    return response;
  }

  /// Runs [action], which replaces the session's tokens. Other requests wait,
  /// so a 401 caused by the old token doesn't end the session.
  static Future<T> changingSession<T>(Future<T> Function() action) async {
    final done = Completer<void>();
    _sessionChange = done.future;
    try {
      return await action();
    } finally {
      _sessionChange = null;
      done.complete();
    }
  }

  static String _currentToken() {
    final session = sessionController.value;
    if (session == null) throw const ApiException(ApiError.sessionExpired);
    return session.accessToken;
  }

  /// One renewal at a time, and none if [staleToken] was already replaced.
  static Future<void> _renew(String staleToken, bool changesSession) async {
    if (!changesSession) await _sessionChange;
    if (_currentToken() != staleToken) return;
    await (_renewing ??= _askForToken(sessionController.value!).whenComplete(() => _renewing = null));
  }

  static Future<void> _askForToken(AuthSession session) async {
    // A network failure here is thrown as is: the session is kept.
    final response = await _once('POST', '/api/accounts/token/refresh/', body: {'refresh': session.refreshToken});
    final current = sessionController.value;
    // Logged out (or in again) while waiting: nothing to renew any more.
    if (current == null || current.refreshToken != session.refreshToken) return;

    final access = response.json['access']?.toString();
    if (response.ok && access != null && access.isNotEmpty) {
      sessionController.value = current.copyWith(accessToken: access);
      return;
    }
    if (response.status == 401 || response.status == 403) {
      _endSession(response.json['code'] == 'session_expired' ? LogoutReason.inactivity : LogoutReason.sessionExpired);
      throw ApiException(ApiError.sessionExpired, statusCode: response.status);
    }
    throw ApiException.fromResponse(response.status, response.json);
  }

  static void _endSession(LogoutReason reason) {
    if (sessionController.value == null) return;
    // Keep an "inactivity" reason if the idle timer already set one.
    logoutReasonNotifier.value ??= reason;
    sessionController.value = null; // -> main.dart returns to the login page
  }

  static Future<ApiResponse> _once(
    String method,
    String path, {
      Object? body,
      String? rawBody,
      String? token,
      Map<String, String>? headers,
      String server = baseUrl,
      Duration? timeout,
  }) async {
    final problem = serverAddressProblem(server, release: releaseMode);
    if (problem != null) throw ApiException(problem);

    final request = http.Request(method, Uri.parse('$server$path'));
    request.headers['Accept'] = 'application/json';
    if (headers != null) request.headers.addAll(headers);
    if (appVersion != null) request.headers['X-App-Version'] = appVersion!;
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final payload = rawBody ?? (body == null ? null : jsonEncode(body));
    if (payload != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(payload);
    }

    final response = await transport
      .send(request)
      .then(http.Response.fromStream)
      .timeout(timeout ?? _timeout);
    final result = ApiResponse(response.statusCode, response.bodyBytes);
    if (result.status == 426) {
      updateRequiredNotifier.value = result.json['min_version']?.toString() ?? '';
      throw ApiException.fromResponse(result.status, result.json, fallback: ApiError.updateRequired);
    }
    return result;
  }
}