import 'dart:convert';

import 'package:economat/api/activation.dart';
import 'package:economat/api/api_client.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/backup_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/delivery_models.dart';
import 'package:economat/api/models/purchase_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/terms_store.dart';
import 'package:economat/components/labels/label_format.dart';
import 'package:flutter/foundation.dart' show Uint8List, debugPrint;

/// The kovo restaurant server's routes the app uses
/// (kovo-server/server/API.md). Transport, tokens and global refusals are in
/// [ApiClient].
class ApiService {
  static const String baseUrl = ApiClient.baseUrl;

  /// Exports and restores carry a whole database.
  static const _backupTimeout = Duration(minutes: 2);

  /// Pages are asked at the server's largest size.
  static const _pageSize = 200;
  static const _maxPages = 50;

  static Future<ApiResponse> _get(String path) => ApiClient.send('GET', path);
  static Future<ApiResponse> _post(String path, [Object? body]) => ApiClient.send('POST', path, body: body);
  static Future<ApiResponse> _patch(String path, Object body) => ApiClient.send('PATCH', path, body: body);

  /// A write that may safely be sent again (see [RequestKey]).
  static Future<ApiResponse> _repeatSafe(String method, String path, Object? body, String key) =>
      ApiClient.send(method, path, body: body, headers: {'Idempotency-Key': key});

  /// Parses each row on its own: one malformed row is skipped (and logged)
  /// instead of making the whole screen fail.
  static List<T> _rows<T>(Object? list, T Function(Map<String, dynamic>) fromJson, String path) {
    final rows = <T>[];
    for (final item in list is List ? list : const []) {
      if (item is! Map<String, dynamic>) continue;
      try {
        rows.add(fromJson(item));
      } catch (e) {
        debugPrint('Skipped an invalid row from $path: $e');
      }
    }
    return rows;
  }

  /// A short list sent whole: either a plain array or `{results: [...]}`.
  static Future<List<T>> _getList<T>(String path, T Function(Map<String, dynamic>) fromJson) async {
    final body = (await _get(path)).orThrow().decoded;
    return _rows(body is Map ? body['results'] : body, fromJson, path);
  }

  /// A list the server sends a page at a time (`{results, has_next}`).
  static Future<List<T>> _getAllPages<T>(String path, T Function(Map<String, dynamic>) fromJson) async {
    final rows = <T>[];
    final separator = path.contains('?') ? '&' : '?';
    for (var page = 1; page <= _maxPages; page++) {
      final body = (await _get('$path${separator}page=$page&page_size=$_pageSize')).orThrow().json;
      rows.addAll(_rows(body['results'], fromJson, path));
      if (body['has_next'] != true) break;
    }
    return rows;
  }

  // ---------------------------------------------------------------------
  // Before signing in
  // ---------------------------------------------------------------------

  static Future<void> checkConnection() async {
    final response = await ApiClient.anonymous('GET', '/api/health/ready', timeout: const Duration(seconds: 8));
    if (!response.ok) {
      throw ApiException.fromResponse(response.status, response.json, fallback: ApiError.serverUnreachable);
    }
  }

  /// Name, language, today, currency, terms version, idle minutes. Updates
  /// [restaurantNotifier].
  static Future<RestaurantInfo> getPublicSettings() async {
    final response = await ApiClient.anonymous('GET', '/api/system/settings/public/', timeout: const Duration(seconds: 8));
    response.orThrow(ApiError.serverUnreachable);
    return restaurantNotifier.value = RestaurantInfo.fromJson(response.json);
  }

  /// Returns the session, and whether this account has accepted the current
  /// terms (the version accepted on this device is sent along).
  /// An activated device also sends its credential: the session is then tied
  /// to it.
  static Future<({AuthSession session, bool termsAccepted})> login({required String email, required String password}) async {
    final device = await loadDeviceActivation();
    final response = await ApiClient.anonymous('POST', '/api/accounts/login/', headers: {
      'X-Kovo-Device': ?device?.credential,
    }, body: {
      'email': email,
      'password': password,
      'terms_version': ?await acceptedTermsVersion(),
    });
    // Revoked by an admin, or unknown here: this activation is over.
    if (const {'device_revoked', 'device_unknown'}.contains(response.json['code'])) {
      await forgetDeviceActivation();
    }
    response.orThrow(ApiError.invalidCredentials);

    final body = response.json;
    final access = body['access']?.toString();
    final user = body['user'];
    if (access == null || access.isEmpty || user is! Map<String, dynamic>) {
      throw const ApiException(ApiError.noToken);
    }
    return (
      session: AuthSession(
        accessToken: access,
        refreshToken: body['refresh']?.toString() ?? '',
        user: CurrentUser.fromJson(user),
      ),
      termsAccepted: (body['terms'] as Map?)?['accepted'] != false,
    );
  }

  /// A request the server refuses because the terms changed shows them, then
  /// is sent again with the new version.
  static Future<ApiResponse> _withTerms(Future<ApiResponse> Function(String? version) request) async {
    var response = await request(await acceptedTermsVersion());
    if (response.json['code'] == 'terms_not_accepted' && (await ApiClient.onTermsRequired?.call() ?? false)) {
      response = await request(await acceptedTermsVersion());
    }
    return response;
  }

  /// Public "Demande" flow: creates a PENDING account an admin approves later.
  /// [role] is 'cook' or 'econome' (the server never grants admin here).
  static Future<void> requestAccount({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await _withTerms((version) => ApiClient.anonymous('POST', '/api/accounts/register/', body: {
      'name': name, 'email': email, 'password': password, 'role': role, 'terms_version': ?version,
    }));
    response.orThrow(ApiError.registerFailed);
  }

  /// An account with no password yet: its owner chooses one from the login
  /// screen. The account then waits for an admin's confirmation.
  static Future<void> chooseRestoredPassword({required String email, required String password}) async {
    final response = await ApiClient.anonymous('POST', '/api/accounts/restore-password/', body: {
      'email': email, 'password': password, 'terms_version': ?await acceptedTermsVersion(),
    });
    // 409 here means someone already chose one.
    if (response.status == 409) throw const ApiException(ApiError.restoreAlreadyPending, statusCode: 409);
    response.orThrow(ApiError.restoreFailed);
  }

  // ---------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------

  /// [token]: the session to close. Passed explicitly because the local
  /// session is cleared first (logout must not wait for the network).
  static Future<void> logout({required String token}) => ApiClient.closeSession(token);

  /// Activity heartbeat. Keeps the server session alive while the user works,
  /// and brings the account's current rights and photo.
  static Future<void> refreshMe() async {
    final body = (await _get('/api/accounts/me/')).orThrow().json;
    final user = body['user'];
    final session = sessionController.value;
    if (user is Map<String, dynamic> && session != null) {
      sessionController.value = session.copyWith(user: CurrentUser.fromJson(user));
    }
    if ((body['terms'] as Map?)?['accepted'] == false) await ApiClient.onTermsRequired?.call();
  }

  static Future<void> acceptTerms(String version) async {
    (await _post('/api/accounts/terms/', {'version': version})).orThrow();
  }

  /// The server rotates the session after a password change: the new tokens
  /// are kept at once, other requests waiting meanwhile.
  static Future<void> changeOwnPassword({required String current, required String newPassword}) =>
      ApiClient.changingSession(() async {
        final response = await ApiClient.send(
          'POST',
          '/api/accounts/change-password/',
          body: {'current_password': current, 'new_password': newPassword},
          changesSession: true,
        );
        response.orThrow(ApiError.passwordChangeFailed);
        final access = response.json['access']?.toString();
        final refresh = response.json['refresh']?.toString();
        final session = sessionController.value;
        if (session != null && access != null) {
          sessionController.value = session.copyWith(accessToken: access, refreshToken: refresh);
        }
      });

  // ---------------------------------------------------------------------
  // Photos
  // ---------------------------------------------------------------------

  /// [dataUrl]: `data:image/jpeg;base64,...`. Returns the new `photo_etag`.
  static Future<String> uploadPhoto(String dataUrl) async {
    final response = await ApiClient.send('PUT', '/api/accounts/me/photo/', body: {'image': dataUrl});
    response.orThrow(ApiError.profileUpdateFailed);
    final etag = response.json['photo_etag']?.toString() ?? '';
    _setOwnPhotoEtag(etag);
    return etag;
  }

  static Future<void> deletePhoto() async {
    (await ApiClient.send('DELETE', '/api/accounts/me/photo/')).orThrow(ApiError.profileUpdateFailed);
    _setOwnPhotoEtag('');
  }

  static void _setOwnPhotoEtag(String etag) {
    final session = sessionController.value;
    if (session != null) {
      sessionController.value = session.copyWith(user: session.user.withPhotoEtag(etag));
    }
  }

  /// One's own photo, or (admins) someone else's.
  static Future<Uint8List> getPhoto(int userId) async {
    final own = userId == sessionController.value?.user.id;
    return (await _get(own ? '/api/accounts/me/photo/' : '/api/accounts/$userId/photo/')).orThrow().bytes;
  }

  // ---------------------------------------------------------------------
  // Accounts (admins)
  // ---------------------------------------------------------------------

  static Future<List<ManagedUser>> getUsers() => _getList('/api/accounts/', ManagedUser.fromJson);

  static Future<int> getPendingAccountsCount() async => (await getUsers()).where((u) => u.awaitsAdmin).length;

  /// The account has no password: its owner chooses one at sign-in, then an
  /// admin confirms it.
  static Future<ManagedUser> createUser({required String name, required String email, required String role}) async {
    final response = await _post('/api/accounts/', {'name': name, 'email': email, 'role': role});
    return ManagedUser.fromJson(response.orThrow(ApiError.accountCreateFailed).json);
  }

  static Future<ManagedUser> updateUser(int id, {String? role, List<String>? permissions, String? status}) async {
    final response = await _patch('/api/accounts/$id/', {
      'role': ?role,
      'permissions': ?permissions,
      'status': ?status,
    });
    return ManagedUser.fromJson(response.orThrow(ApiError.accountUpdateFailed).json);
  }

  /// The account can never sign in again; its name stays in the history.
  static Future<void> deleteUser(int id) async {
    (await ApiClient.send('DELETE', '/api/accounts/$id/')).orThrow(ApiError.accountDeleteFailed);
  }

  // ---------------------------------------------------------------------
  // Stock
  // ---------------------------------------------------------------------

  static Future<StockSummary> getSummary() async {
    final body = (await _get('/api/stock/summary/')).orThrow().json;
    noteServerToday(body['today']);
    return StockSummary.fromJson(body);
  }

  static Future<List<StockAlert>> getAlerts() => _getList('/api/alerts/', StockAlert.fromJson);

  static Future<void> markAlertRead(int id) async {
    (await _post('/api/alerts/$id/read/')).orThrow();
  }

  static Future<void> markAllAlertsRead() async {
    (await _post('/api/alerts/read-all/')).orThrow();
  }

  static Future<List<Article>> getArticles() async {
    final body = (await _get('/api/articles/')).orThrow().decoded;
    if (body is Map) noteServerToday(body['today']);
    return _rows(body is Map ? body['results'] : body, Article.fromJson, '/api/articles/');
  }

  static Future<Article> getArticle(int id) async =>
      Article.fromJson((await _get('/api/articles/$id/')).orThrow().json);

  /// The product with its open lots.
  static Future<ProductSheet> getProductSheet(int id) async =>
      ProductSheet.fromJson((await _get('/api/articles/$id/')).orThrow().json);

  /// [changes]: name, category, unit, min_threshold, storage_location.
  static Future<Article> updateArticle(int id, Map<String, dynamic> changes) async {
    final response = await _patch('/api/articles/$id/', changes);
    return Article.fromJson(response.orThrow(ApiError.saveFailed).json);
  }

  /// Only a product that never had a lot.
  static Future<void> deleteArticle(int id) async {
    (await ApiClient.send('DELETE', '/api/articles/$id/')).orThrow(ApiError.deleteFailed);
  }

  /// After a count: the lot's real quantity and/or its expiry date (null
  /// removes it). [changeExpiry] says whether the date is being changed.
  static Future<void> correctLot(int id, {
    int? quantity, DateTime? expiry, bool changeExpiry = false, String note = '', required String key,
  }) async {
    final response = await _repeatSafe('POST', '/api/batches/$id/correct/', {
      'quantity': ?quantity,
      if (changeExpiry) 'expiry_date': expiry == null ? null : civilDate(expiry),
      if (note.trim().isNotEmpty) 'note': note.trim(),
    }, key);
    response.orThrow(ApiError.saveFailed);
  }

  /// What's left leaves as a "deletion"; the lot stays in the history.
  static Future<void> deleteLot(int id, {required String key}) async {
    (await _repeatSafe('DELETE', '/api/batches/$id/', null, key)).orThrow(ApiError.deleteFailed);
  }

  static Future<List<StorageLocation>> getLocations() => _getList('/api/locations/', StorageLocation.fromJson);

  /// An empty [code] lets the server make one.
  static Future<void> saveLocation({int? id, required String name, required String code}) async {
    final body = {'name': name.trim(), if (code.isNotEmpty) 'code': code};
    final response = id == null ? await _post('/api/locations/', body) : await _patch('/api/locations/$id/', body);
    response.orThrow(ApiError.saveFailed);
  }

  /// Its products stay, without a location.
  static Future<void> deleteLocation(int id) async {
    (await ApiClient.send('DELETE', '/api/locations/$id/')).orThrow(ApiError.deleteFailed);
  }

  /// Every lot with portions left, newest first.
  static Future<List<Lot>> getOpenLots() => _getAllPages('/api/batches/', Lot.fromJson);

  /// What a label, a typed code or a scanned value points to.
  static Future<ScanResult> scan(String value) async =>
      ScanResult.fromJson((await _post('/api/scan/', {'value': value})).orThrow().json);

  /// A kitchen exit (`kitchen_exit`) or a loss (`loss`) from one lot.
  static Future<void> recordMovement({
    required String type, required int lotId, required int quantity, String note = '', required String key,
  }) async {
    final response = await _repeatSafe('POST', '/api/movements/', {
      'type': type,
      'lot': lotId,
      'quantity': quantity,
      if (note.trim().isNotEmpty) 'note': note.trim(),
    }, key);
    response.orThrow(ApiError.saveFailed);
  }

  /// The restaurant's label sheet (any signed-in account may read it).
  static Future<LabelFormat> getLabelFormat() async =>
      LabelFormat.fromJson((await _get('/api/system/settings/')).orThrow().json['label_format']);

  /// One page of the history, newest first (needs `view_history`).
  /// [filters]: type, article, lot, user, from, to, q.
  static Future<({List<MovementItem> rows, bool hasNext, int count})> getMovements(
    Map<String, String> filters, {int page = 1, int pageSize = 50,
  }) async {
    const path = '/api/movements/';
    final query = Uri(queryParameters: {...filters, 'page': '$page', 'page_size': '$pageSize'}).query;
    final body = (await _get('$path?$query')).orThrow().json;
    return (
      rows: _rows(body['results'], MovementItem.fromJson, path),
      hasNext: body['has_next'] == true,
      count: (body['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// The newest history lines (needs `view_history`).
  static Future<List<MovementItem>> getRecentMovements(int count) async {
    const path = '/api/movements/';
    final body = (await _get('$path?page=1&page_size=$count')).orThrow().json;
    return _rows(body['results'], MovementItem.fromJson, path);
  }

  /// Kitchen exits and losses of one day (needs `view_history`).
  static Future<List<MovementItem>> getExitsOn(DateTime day) => _getAllPages(
    '/api/movements/?type=kitchen_exit,loss&from=${civilDate(day)}&to=${civilDate(day)}',
    MovementItem.fromJson,
  );

  /// Deliveries of one day (needs `validate_deliveries`).
  static Future<List<DeliveryItem>> getDeliveriesOn(DateTime day) => _getAllPages(
    '/api/deliveries/?from=${civilDate(day)}&to=${civilDate(day)}',
    DeliveryItem.fromJson,
  );

  /// A new reference and [lots] lot codes for the delivery form.
  static Future<({String reference, List<String> lotCodes})> deliveryCodes(int lots) async {
    final body = (await _post('/api/deliveries/codes/', {'lots': lots})).orThrow().json;
    return (reference: body['reference']?.toString() ?? '', lotCodes: stringList(body['lot_codes']));
  }

  static Future<SavedDelivery> saveDelivery(Map<String, dynamic> delivery, {required String key}) async {
    final response = await _repeatSafe('POST', '/api/deliveries/', delivery, key);
    return SavedDelivery.fromJson(response.orThrow(ApiError.saveFailed).json);
  }

  /// The latest [count] deliveries (needs `validate_deliveries`).
  static Future<List<DeliveryRecord>> getLatestDeliveries(int count) async {
    const path = '/api/deliveries/';
    final body = (await _get('$path?page=1&page_size=$count')).orThrow().json;
    return _rows(body['results'], DeliveryRecord.fromJson, path);
  }

  /// Every lot bought between two days (needs `view_prices`), all pages.
  static Future<PurchaseReport> getPurchases({
    required DateTime from, required DateTime to, int? supplier, int? category,
  }) async {
    const path = '/api/purchases/';
    final query = Uri(queryParameters: {
      'from': civilDate(from),
      'to': civilDate(to),
      if (supplier != null) 'supplier': '$supplier',
      if (category != null) 'category': '$category',
      'page_size': '$_pageSize',
    }).query;
    final purchases = <Purchase>[];
    var total = 0.0;
    for (var page = 1; page <= _maxPages; page++) {
      final body = (await _get('$path?$query&page=$page')).orThrow().json;
      purchases.addAll(_rows(body['results'], Purchase.fromJson, path));
      total = double.tryParse(body['total']?.toString() ?? '') ?? 0;
      if (body['has_next'] != true) break;
    }
    return PurchaseReport(purchases: purchases, total: total);
  }

  /// Each supplier's latest, lowest and highest price for one product.
  static Future<List<SupplierPrice>> getPriceHistory(int article) async {
    const path = '/api/purchases/prices/';
    final body = (await _get('$path?article=$article')).orThrow().json;
    return _rows(body['suppliers'], SupplierPrice.fromJson, path);
  }

  /// The last price paid to this supplier for this product, or null.
  static Future<String?> getPriceHint({required int article, required int supplier}) async {
    final body = (await _get('/api/deliveries/price-hint/?article=$article&supplier=$supplier')).orThrow().json;
    return body['unit_price']?.toString();
  }

  // ---------------------------------------------------------------------
  // Categories and suppliers
  // ---------------------------------------------------------------------

  static Future<List<CategoryRules>> getCategories() => _getList('/api/categories/', CategoryRules.fromJson);

  static Future<CategoryRules> createCategory(String name) async {
    final response = await _post('/api/categories/', {'name': name.trim()});
    return CategoryRules.fromJson(response.orThrow(ApiError.categorySaveFailed).json);
  }

  static Future<CategoryRules> updateCategoryRules(CategoryRules draft) async {
    final response = await _patch('/api/categories/${draft.id}/', draft.toRulesJson());
    return CategoryRules.fromJson(response.orThrow(ApiError.categorySaveFailed).json);
  }

  /// Only an empty category.
  static Future<void> deleteCategory(int id) async {
    (await ApiClient.send('DELETE', '/api/categories/$id/')).orThrow(ApiError.deleteFailed);
  }

  static Future<List<Supplier>> getSuppliers() => _getList('/api/suppliers/', Supplier.fromJson);

  /// id == null -> creation (POST), otherwise update (PATCH).
  static Future<Supplier> saveSupplier({int? id, required Map<String, dynamic> payload}) async {
    final response = id == null
        ? await _post('/api/suppliers/', payload)
        : await _patch('/api/suppliers/$id/', payload);
    return Supplier.fromJson(response.orThrow(ApiError.supplierSaveFailed).json);
  }

  /// Suppliers are turned off rather than deleted: past lots and deliveries
  /// keep them.
  static Future<Supplier> setSupplierActive(int id, bool active) async {
    final response = await _patch('/api/suppliers/$id/', {'is_active': active});
    return Supplier.fromJson(response.orThrow(ApiError.supplierSaveFailed).json);
  }

  // ---------------------------------------------------------------------
  // Restaurant settings, reset, backups (admins)
  // ---------------------------------------------------------------------

  static Future<RestaurantSettings> getSettings() async =>
      RestaurantSettings.fromJson((await _get('/api/system/settings/')).orThrow().json);

  /// [changes]: only the fields to change. Updates [restaurantNotifier], so the
  /// top bar and login screen follow.
  static Future<RestaurantSettings> updateSettings(Map<String, dynamic> changes) async {
    final body = (await _patch('/api/system/settings/', changes)).orThrow(ApiError.settingsSaveFailed).json;
    restaurantNotifier.value = RestaurantInfo.fromJson(body);
    return RestaurantSettings.fromJson(body);
  }

  static Future<SupportAccess> openSupportAccess(String reason) async {
    final response = await _post('/api/system/support-access/', {'reason': reason.trim()});
    return SupportAccess.fromJson(response.orThrow(ApiError.saveFailed).json);
  }

  static Future<SupportAccess> closeSupportAccess() async {
    final response = await ApiClient.send('DELETE', '/api/system/support-access/');
    return SupportAccess.fromJson(response.orThrow(ApiError.saveFailed).json);
  }

  /// One page of the audit log, newest first. [action] is a prefix ("device.").
  static Future<({List<AuditEntry> rows, bool hasNext})> getAudit({
    String action = '', DateTime? from, DateTime? to, int page = 1,
  }) async {
    const path = '/api/system/audit/';
    final query = Uri(queryParameters: {
      if (action.isNotEmpty) 'action': action,
      if (from != null) 'from': civilDate(from),
      if (to != null) 'to': civilDate(to),
      'page': '$page',
      'page_size': '30',
    }).query;
    final body = (await _get('$path?$query')).orThrow().json;
    return (rows: _rows(body['results'], AuditEntry.fromJson, path), hasNext: body['has_next'] == true);
  }

  static Future<List<Device>> getDevices({bool includeRevoked = false}) =>
      _getList('/api/devices/${includeRevoked ? '?include_revoked=1' : ''}', Device.fromJson);

  static Future<void> renameDevice(String id, String name) async {
    (await _patch('/api/devices/$id/', {'name': name.trim()})).orThrow(ApiError.saveFailed);
  }

  /// Signs the device out at once.
  static Future<void> revokeDevice(String id) async {
    (await _post('/api/devices/$id/revoke/')).orThrow(ApiError.saveFailed);
  }

  /// Removes all stock data and every non-admin account.
  static Future<void> resetDatabase(String password) async {
    final response = await ApiClient.send('POST', '/api/system/reset/', body: {'password': password}, timeout: _backupTimeout);
    response.orThrow(ApiError.resetFailed);
  }

  /// The file, made by the server in one go. Returned byte for byte: it is
  /// saved as received.
  static Future<Uint8List> exportBackup(BackupKind kind, String password) async {
    final response = await ApiClient.send('POST', '/api/backup/${kind.name}/export/',
        body: {'password': password}, timeout: _backupTimeout);
    return response.orThrow(ApiError.exportFailed).bytes;
  }

  static Future<Map<String, dynamic>> _restore(
    BackupKind kind, BackupFile file, String password, bool dryRun, String? confirmName,
  ) async {
    final options = jsonEncode({
      'password': password,
      'dry_run': dryRun,
      'confirm_restaurant_name': ?confirmName,
    });
    // The file's own text goes in untouched: its fingerprint covers it.
    final body = '${options.substring(0, options.length - 1)},"file":${file.text}}';
    final response = await ApiClient.send('POST', '/api/backup/${kind.name}/restore/', rawBody: body, timeout: _backupTimeout);
    if (response.json['code'] == 'not_a_backup') throw ApiException(kind.wrongFile, statusCode: response.status);
    return response.orThrow(ApiError.restoreFailed).json;
  }

  /// [dryRun] only counts, to show what will happen first. A file from another
  /// restaurant needs its name in [confirmName].
  static Future<AccountsRestoreResult> restoreAccounts(
    BackupFile file, String password, {required bool dryRun, String? confirmName,
  }) async => AccountsRestoreResult.fromJson(await _restore(BackupKind.accounts, file, password, dryRun, confirmName));

  /// Only into an empty stock.
  static Future<DataRestoreResult> restoreData(
    BackupFile file, String password, {required bool dryRun, String? confirmName,
  }) async => DataRestoreResult.fromJson(await _restore(BackupKind.data, file, password, dryRun, confirmName));
}