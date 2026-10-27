import 'dart:convert';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:http/http.dart' as http;



class ApiService {
  // Replace the HTTPS or fixed IP later
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://192.168.1.4:8000',
  );

  static Map<String, String> _authHeaders() {
    final token = sessionController.value?.accessToken;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Single entry point for all authenticated requests. The backend
  /// returns a 401 status on ANY endpoint whenever the token's `sid`
  /// no longer matches the user's active session (due to logout,
  /// a newer login taking over, or inactivity timeout).
  /// The local session is then cleared: main.dart listens for this change
  /// and redirects to the login page from any screen.

  static Future<http.Response> _send(Future<http.Response> Function() request) async {
    final response = await request().timeout(const Duration(seconds: 10));
    if (response.statusCode == 401 && sessionController.value != null) {
      sessionController.value = null;
      throw const ApiException(ApiError.sessionExpired);
    }
    return response;
  }

  static Future<http.Response> _get(String path) => _send(() => http.get(Uri.parse('$baseUrl$path'), headers: _authHeaders()));

  static Future<http.Response> _post(String path, [Object? body]) => _send(() => http.post(
    Uri.parse('$baseUrl$path'),
    headers: _authHeaders(),
    body: body == null ? null : jsonEncode(body),
  ));

  static Future<http.Response> _patch(String path, Object body) => _send(() => http.patch(
    Uri.parse('$baseUrl$path'),
    headers: _authHeaders(),
    body: jsonEncode(body),
  ));

  static Future<http.Response> _delete(String path) => _send(() => http.delete(Uri.parse('$baseUrl$path'), headers: _authHeaders()));

  /// DRF answers 400 with {"field": ["message", ...]}: lets us tell a
  /// duplicate name apart from a generic failure.
  static Map<String, dynamic> _fieldErrors(http.Response r) => r.statusCode == 400 ? _decode(utf8.decode(r.bodyBytes)) : const {};

  static Future<List<dynamic>> _getList(String path) async {
    final response = await _get(path);
    if (response.statusCode != 200) {
      throw ApiException(ApiError.unknown, statusCode: response.statusCode);
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    return decoded is List ? decoded : [];
  }

  // ---------------------------------------------------------------------
  // Unauthenticated
  // ---------------------------------------------------------------------

  static Future<void> checkConnection() async {
    final response = await http
      .get(Uri.parse('$baseUrl/api/health/'))
      .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw ApiException(ApiError.serverUnreachable, statusCode: response.statusCode);
    }
  }

  static Future<Branding> getBrand() async {
    final response = await http
      .get(Uri.parse('$baseUrl/api/system/branding/'))
      .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw ApiException(ApiError.brandingFetchFailed, statusCode: response.statusCode);
    }
    return Branding.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  /// Login returns the access token, refresh token, and full user object directly
  /// (role, permissions...): no need for a second call to /me/.
  static Future<AuthSession> login({required String email, required String password}) async {
    final response = await http
      .post(
        Uri.parse('$baseUrl/api/accounts/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      )
      .timeout(const Duration(seconds: 10));

    final body = _decode(utf8.decode(response.bodyBytes));

    if (response.statusCode != 200) {
      throw const ApiException(ApiError.invalidCredentials);
    }

    final access = body['access']?.toString();
    final refresh = body['refresh']?.toString();
    final userJson = body['user'] as Map<String, dynamic>?;
    if (access == null || access.isEmpty || userJson == null) {
      throw const ApiException(ApiError.noToken);
    }

    return AuthSession(
      accessToken: access,
      refreshToken: refresh ?? '',
      user: CurrentUser.fromJson(userJson),
    );
  }

  // ---------------------------------------------------------------------
  // Authenticated (automatically uses the current session)
  // ---------------------------------------------------------------------
  static Future<void> logout() async {
    final response = await _post('/api/accounts/logout/');
    if (response.statusCode != 200) {
      throw const ApiException(ApiError.logoutFailed);
    }
  }

  static Future<List<Article>> getArticles() async => (await _getList('/api/articles/')).map((e) => Article.fromJson(e)).toList();
  static Future<List<Category>> getCategories() async => (await _getList('/api/categories/')).map((e) => Category.fromJson(e)).toList();
  static Future<List<Batch>> getBatches() async => (await _getList('/api/batches/')).map((e) => Batch.fromJson(e)).toList();
  static Future<List<AlertItem>> getAlerts() async => (await _getList('/api/alerts/')).map((e) => AlertItem.fromJson(e)).toList();
  static Future<List<MovementItem>> getMovements() async => (await _getList('/api/movements/')).map((e) => MovementItem.fromJson(e)).toList();
  static Future<List<DeliveryItem>> getDeliveries() async => (await _getList('/api/deliveries/')).map((e) => DeliveryItem.fromJson(e)).toList();

  /// Server-side admin-only (GET /api/accounts/). Returns 0 without error
  /// for non-admin roles: this does not block the dashboard.
  static Future<int> getPendingAccountsCount() async {
    try {
      final list = await _getList('/api/accounts/');
      return list.where((u) => (u as Map)['status'] == 'pending').length;
    } on ApiException catch (e) {
      if (e.error == ApiError.sessionExpired) rethrow;
      return 0;
    }
  }

  static Map<String, dynamic> _decode(String responseBody) {
    if (responseBody.isEmpty) return {};
    final decoded = jsonDecode(responseBody);
    return decoded is Map<String, dynamic> ? decoded : {};
  }

  /// Edit ONLY the photo here (name/email cannot be edited on this
  /// screen). Update the result in sessionController so that CurrentUser
  /// remains in sync everywhere (bottom bar, dashboard, etc.) without requiring a re-login.
  static Future<void> updateSelfPhoto(String photoUrl) async {
    final response = await _patch('/api/accounts/me/', {'photo_url': photoUrl});
    if (response.statusCode != 200) {
      throw ApiException(ApiError.profileUpdateFailed, statusCode: response.statusCode);
    }
    final updated = CurrentUser.fromJson(_decode(utf8.decode(response.bodyBytes)));
    final current = sessionController.value;
    if (current != null) {
      sessionController.value = AuthSession(accessToken: current.accessToken, refreshToken: current.refreshToken, user: updated);
    }
  }

  /// The backend rotates the session (issuing new access/refresh tokens) following a
  /// password change; we must capture these immediately—otherwise, the
  /// next call will fail with a 401 error, unnecessarily logging the user out.
  static Future<void> changeOwnPassword({required String current, required String newPassword}) async {
    final response = await _send(() => http.post(
      Uri.parse('$baseUrl/api/accounts/change-password/'),
      headers: _authHeaders(),
      body: jsonEncode({'current_password': current, 'new_password': newPassword}),
    ));

    if (response.statusCode != 200) {
      throw ApiException(ApiError.passwordChangeFailed, statusCode: response.statusCode);
    }

    final body = _decode(utf8.decode(response.bodyBytes));
    final access = body['access']?.toString();
    final refresh = body['refresh']?.toString();
    final session = sessionController.value;
    if (session != null && access != null) {
      sessionController.value = AuthSession(accessToken: access, refreshToken: refresh ?? session.refreshToken, user: session.user);
    }
  }


  static Future<List<ManagedUser>> getUsers() async => (await _getList('/api/accounts/')).map((e) => ManagedUser.fromJson(e as Map<String, dynamic>)).toList();

  static Future<ManagedUser> updateUser(int id, {String? role, List<String>? permissions, String? status}) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = role;
    if (permissions != null) body['permissions'] = permissions;
    if (status != null) body['status'] = status;

    final response = await _patch('/api/accounts/$id/', body);
    if (response.statusCode != 200) {
      throw ApiException(ApiError.accountUpdateFailed, statusCode: response.statusCode);
    }
    return ManagedUser.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  /// Used for both "Deleting" and "Declining" a request
  /// (declining a pending request = deleting the PENDING account).
  static Future<void> deleteUser(int id) async {
    final response = await _send(() => http.delete(Uri.parse('$baseUrl/api/accounts/$id/'), headers: _authHeaders()));
    if (response.statusCode != 204) {
      throw ApiException(ApiError.accountDeleteFailed, statusCode: response.statusCode);
    }
  }


  // ---------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------

  static Future<List<CategoryRules>> getCategoryRules() async => (await _getList('/api/categories/')).map((e) => CategoryRules.fromJson(e as Map<String, dynamic>)).toList();

  static Future<CategoryRules> createCategory(String name) async {
    final response = await _post('/api/categories/', {'name': name.trim()});
    if (response.statusCode != 201) {
      final duplicate = _fieldErrors(response).containsKey('name');
      throw ApiException(duplicate ? ApiError.nameAlreadyUsed : ApiError.categorySaveFailed, statusCode: response.statusCode);
    }
    return CategoryRules.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  static Future<CategoryRules> updateCategoryRules(CategoryRules draft) async {
    final response = await _patch('/api/categories/${draft.id}/', draft.toRulesJson());
    if (response.statusCode != 200) {
      throw ApiException(ApiError.categorySaveFailed, statusCode: response.statusCode);
    }
    return CategoryRules.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  static Future<List<Supplier>> getSuppliers() async => (await _getList('/api/suppliers/')).map((e) => Supplier.fromJson(e as Map<String, dynamic>)).toList();

  /// id == null -> creation (POST), otherwise update (PATCH).
  static Future<Supplier> saveSupplier({int? id, required Map<String, dynamic> payload}) async {
    final response = id == null
      ? await _post('/api/suppliers/', payload)
      : await _patch('/api/suppliers/$id/', payload);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final errors = _fieldErrors(response);
      throw ApiException(
        errors.containsKey('name') ? ApiError.nameAlreadyUsed
          : errors.containsKey('email') ? ApiError.invalidEmail
          : ApiError.supplierSaveFailed,
        statusCode: response.statusCode,
      );
    }
    return Supplier.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  /// Batch/Delivery.supplier are SET_NULL server-side: history is kept.
  static Future<void> deleteSupplier(int id) async {
    final response = await _delete('/api/suppliers/$id/');
    if (response.statusCode != 204) {
      throw ApiException(ApiError.supplierDeleteFailed, statusCode: response.statusCode);
    }
  }

  /// Updates brandingNotifier: the app bar and login screen follow automatically.
  static Future<void> updateBranding({String? name, bool restore = false}) async {
    final response = await _patch('/api/system/branding/', restore ? {'restore': true} : {'name': name});
    if (response.statusCode != 200) {
      throw ApiException(ApiError.brandingUpdateFailed, statusCode: response.statusCode);
    }
    brandingNotifier.value = Branding.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  static Future<void> wipeDatabase() async {
    final response = await _post('/api/system/wipe/');
    if (response.statusCode != 200) {
      throw ApiException(ApiError.databaseWipeFailed, statusCode: response.statusCode);
    }
  }

  /// The server has no export endpoint: the backup is assembled client-side
  /// from the existing lists, as raw JSON (nothing lost in model mapping).
  /// Admin only (/api/accounts/ is admin-only).
  static Future<Map<String, dynamic>> buildBackup() async {
    const sources = {
      'categories': '/api/categories/',
      'suppliers': '/api/suppliers/',
      'articles': '/api/articles/',
      'batches': '/api/batches/',
      'movements': '/api/movements/',
      'deliveries': '/api/deliveries/',
      'alerts': '/api/alerts/',
      'users': '/api/accounts/',
    };
    final lists = await Future.wait(sources.values.map(_getList));
    final brand = brandingNotifier.value;
    return {
      'format': 'economat-backup',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'branding': {'name': brand?.name, 'is_custom': brand?.isCustom},
      'data': Map.fromIterables(sources.keys, lists),
    };
  }
}