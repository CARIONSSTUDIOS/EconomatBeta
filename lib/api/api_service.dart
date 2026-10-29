import 'dart:convert';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;



class ApiService {
  /// Server address, chosen at build time:
  ///   flutter run --dart-define=API_URL=https://economat.local
  /// The default is for development only. In production use HTTPS: over
  /// HTTP, passwords and tokens travel in clear text on the Wi-Fi (Settings
  /// shows a warning), and iOS / Android block HTTP unless explicitly allowed.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://172.20.10.2:8000',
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
      // Keep an "inactivity" reason if the idle timer already set one.
      logoutReasonNotifier.value ??= LogoutReason.sessionExpired;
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

  /// Like [_decode] but never throws: error bodies can be HTML (proxy 502,
  /// Django debug page) or empty.
  static Map<String, dynamic> _safeDecode(http.Response r) {
    try {
      return _decode(utf8.decode(r.bodyBytes));
    } catch (_) {
      return const {};
    }
  }

  /// DRF field error (`{"email": ["..."]}`) flattened to one string, or null.
  static String? _fieldMessage(Map<String, dynamic> errors, String field) {
    final value = errors[field];
    if (value is List && value.isNotEmpty) return value.map((e) => e.toString()).join(' ');
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  /// Parses each row on its own: one malformed row is skipped (and logged)
  /// instead of making the whole screen fail.
  static Future<List<T>> _getRows<T>(String path, T Function(Map<String, dynamic>) fromJson) async {
    final rows = <T>[];
    for (final item in await _getList(path)) {
      if (item is! Map<String, dynamic>) continue;
      try {
        rows.add(fromJson(item));
      } catch (e) {
        debugPrint('Skipped an invalid row from $path: $e');
      }
    }
    return rows;
  }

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

    // 403 = right password but the account can't sign in; the server says why.
    if (response.statusCode == 403) {
      throw ApiException(
        switch (_safeDecode(response)['status']) {
          'pending' => ApiError.accountPending,
          'rejected' => ApiError.accountRejected,
          'to_restore' => ApiError.accountToRestore,
          'restored' => ApiError.accountRestorePending,
          _ => ApiError.accountDisabled,
        },
        statusCode: 403,
      );
    }
    if (response.statusCode == 429) {
      throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    }
    if (response.statusCode != 200) {
      throw ApiException(ApiError.invalidCredentials, statusCode: response.statusCode);
    }

    final body = _safeDecode(response);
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

  /// Public "Demande" flow: creates a PENDING account an admin approves later.
  /// [role] is 'cook' or 'econome' (the server never grants admin here).
  static Future<void> requestAccount({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await http
        .post(
      Uri.parse('$baseUrl/api/accounts/register/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password, 'role': role}),
    )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 201) return;
    if (response.statusCode == 429) {
      throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    }

    final errors = _safeDecode(response);
    final emailError = _fieldMessage(errors, 'email');
    if (emailError != null) {
      // Django: "user with this email already exists." vs "Enter a valid email address."
      throw ApiException(
        emailError.contains('exist') ? ApiError.emailAlreadyUsed : ApiError.invalidEmail,
        statusCode: response.statusCode,
      );
    }
    final passwordError = _fieldMessage(errors, 'password');
    if (passwordError != null) {
      throw ApiException(ApiError.passwordRejected, statusCode: response.statusCode, detail: passwordError);
    }
    if (errors.containsKey('name')) {
      throw ApiException(ApiError.emptyFields, statusCode: response.statusCode);
    }
    throw ApiException(ApiError.registerFailed, statusCode: response.statusCode);
  }

  /// Restored account (no password yet): its owner chooses one from the login
  /// screen. The account then waits for an admin's confirmation.
  static Future<void> chooseRestoredPassword({required String email, required String password}) async {
    final response = await http
        .post(
      Uri.parse('$baseUrl/api/accounts/restore-password/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) return;
    if (response.statusCode == 429) throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    if (response.statusCode == 409) throw const ApiException(ApiError.restoreAlreadyPending, statusCode: 409);
    final detail = _safeDecode(response)['detail']?.toString();
    throw ApiException(
      switch (detail) {
        'Password too short' => ApiError.passwordTooShort,
        'No account waiting for a new password' => ApiError.restoreNotAvailable,
        null => ApiError.restoreFailed,
        _ => ApiError.passwordRejected, // Django validators: shown as sent
      },
      statusCode: response.statusCode,
      detail: detail,
    );
  }

  // ---------------------------------------------------------------------
  // Authenticated (automatically uses the current session)
  // ---------------------------------------------------------------------
  /// [token]: the session to close. Passed explicitly because the local
  /// session is cleared first (logout must not wait for the network).
  static Future<void> logout({required String token}) async {
    final response = await http
        .post(Uri.parse('$baseUrl/api/accounts/logout/'), headers: {'Authorization': 'Bearer $token'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw const ApiException(ApiError.logoutFailed);
    }
  }

  /// Activity heartbeat (web: /api/auth/ping -> /api/accounts/me/). Keeps the
  /// server session alive while the user works; a 401 logs out through _send.
  static Future<void> ping() async {
    await _get('/api/accounts/me/');
  }

  static Future<List<Article>> getArticles() => _getRows('/api/articles/', Article.fromJson);
  static Future<List<Category>> getCategories() => _getRows('/api/categories/', Category.fromJson);
  static Future<List<Batch>> getBatches() => _getRows('/api/batches/', Batch.fromJson);
  static Future<List<MovementItem>> getMovements() => _getRows('/api/movements/', MovementItem.fromJson);
  static Future<List<DeliveryItem>> getDeliveries() => _getRows('/api/deliveries/', DeliveryItem.fromJson);

  /// Server-side admin-only (GET /api/accounts/). Returns 0 without error
  /// for non-admin roles: this does not block the dashboard.
  static Future<int> getPendingAccountsCount() async {
    try {
      final list = await _getList('/api/accounts/');
      return list.where((u) => kAwaitingAdminStatuses.contains((u as Map)['status'])).length;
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

    if (response.statusCode == 400) {
      final detail = _safeDecode(response)['detail']?.toString();
      throw ApiException(
        switch (detail) {
          'Current password incorrect' => ApiError.currentPasswordIncorrect,
          'Password too short' => ApiError.passwordTooShort,
          _ => ApiError.passwordRejected, // Django validators: shown as sent
        },
        statusCode: 400,
        detail: detail,
      );
    }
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


  static Future<List<ManagedUser>> getUsers() => _getRows('/api/accounts/', ManagedUser.fromJson);

  /// Status changes must also send [isActive] (like the web): the server's
  /// token check and login both look at `is_active`.
  static Future<ManagedUser> updateUser(int id, {String? role, List<String>? permissions, String? status, bool? isActive}) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = role;
    if (permissions != null) body['permissions'] = permissions;
    if (status != null) body['status'] = status;
    if (isActive != null) body['is_active'] = isActive;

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

  static Future<List<CategoryRules>> getCategoryRules() => _getRows('/api/categories/', CategoryRules.fromJson);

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

  static Future<List<Supplier>> getSuppliers() => _getRows('/api/suppliers/', Supplier.fromJson);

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

  /// Web parity: suppliers are deactivated, not deleted (keeps the link on
  /// past batches and deliveries).
  static Future<Supplier> setSupplierActive(int id, bool active) async {
    final response = await _patch('/api/suppliers/$id/', {'is_active': active});
    if (response.statusCode != 200) {
      throw ApiException(ApiError.supplierSaveFailed, statusCode: response.statusCode);
    }
    return Supplier.fromJson(_decode(utf8.decode(response.bodyBytes)));
  }

  /// Accounts export (admin only). The server checks [password] itself and
  /// returns the ready-made file content; passwords are never included.
  static Future<Map<String, dynamic>> exportAccounts(String password) async {
    final response = await _post('/api/accounts/export/', {'password': password});
    if (response.statusCode == 200) return _decode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 429) throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    if (response.statusCode == 403 && _safeDecode(response)['detail'] == 'Incorrect password') {
      throw const ApiException(ApiError.incorrectPassword, statusCode: 403);
    }
    throw ApiException(ApiError.exportFailed, statusCode: response.statusCode);
  }

  /// Accounts restore (admin only): sends the accounts file; the server checks
  /// [password]. [dryRun] only counts, to show what will happen first.
  static Future<AccountsRestoreResult> restoreAccounts(Map<String, dynamic> file, String password, {required bool dryRun}) async {
    final response = await _post('/api/accounts/restore/', {'password': password, 'file': file, 'dry_run': dryRun});
    if (response.statusCode == 200) return AccountsRestoreResult.fromJson(_decode(utf8.decode(response.bodyBytes)));
    if (response.statusCode == 429) throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    final detail = _safeDecode(response)['detail'];
    if (response.statusCode == 403 && detail == 'Incorrect password') {
      throw const ApiException(ApiError.incorrectPassword, statusCode: 403);
    }
    if (response.statusCode == 400 && detail == 'Not an accounts export file') {
      throw const ApiException(ApiError.notAnAccountsFile, statusCode: 400);
    }
    throw ApiException(ApiError.restoreFailed, statusCode: response.statusCode);
  }

  /// Data restore (admin only), on an empty stock: sends the data file; the
  /// server checks [password]. [dryRun] only checks and counts.
  static Future<DataRestoreResult> restoreData(Map<String, dynamic> file, String password, {required bool dryRun}) async {
    final response = await _post('/api/system/restore/', {'password': password, 'file': file, 'dry_run': dryRun});
    if (response.statusCode == 200) return DataRestoreResult.fromJson(_decode(utf8.decode(response.bodyBytes)));
    if (response.statusCode == 429) throw const ApiException(ApiError.tooManyAttempts, statusCode: 429);
    if (response.statusCode == 409) throw const ApiException(ApiError.stockNotEmpty, statusCode: 409);
    final detail = _safeDecode(response)['detail'];
    if (response.statusCode == 403 && detail == 'Incorrect password') {
      throw const ApiException(ApiError.incorrectPassword, statusCode: 403);
    }
    if (response.statusCode == 400 && detail == 'Not a data export file') {
      throw const ApiException(ApiError.notADataFile, statusCode: 400);
    }
    throw ApiException(ApiError.restoreFailed, statusCode: response.statusCode);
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
  /// Like the web export, a list the caller may not read (403) is exported
  /// empty instead of failing the whole backup.
  static Future<List<dynamic>> _getListOrEmpty(String path) async {
    try {
      return await _getList(path);
    } on ApiException catch (e) {
      if (e.error == ApiError.sessionExpired) rethrow;
      return const [];
    }
  }

  /// Data export: everything EXCEPT the accounts (those have their own,
  /// password-protected export: [exportAccounts]).
  static Future<Map<String, dynamic>> buildDataBackup() async {
    const sources = {
      'categories': '/api/categories/',
      'suppliers': '/api/suppliers/',
      'articles': '/api/articles/',
      'batches': '/api/batches/',
      'movements': '/api/movements/',
      'deliveries': '/api/deliveries/',
      'alerts': '/api/alerts/',
    };
    final lists = await Future.wait(sources.values.map(_getListOrEmpty));
    final brand = brandingNotifier.value;
    return {
      'format': 'economat-data',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'branding': {'name': brand?.name, 'is_custom': brand?.isCustom},
      'data': Map.fromIterables(sources.keys, lists),
    };
  }
}