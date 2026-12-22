/// A stand-in for the kovo restaurant server: the answers below have the shape
/// of kovo-server/server/apps/*/views.py and serializers.py.
library;

import 'dart:convert';

import 'package:economat/api/api_client.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/photo_cache.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/terms_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const publicSettings = {
  'restaurant': {'id': 'r_1', 'slug': 'lecarre'},
  'name': 'Le Carré',
  'language': 'fr',
  'time_zone': 'Africa/Dakar',
  'today': '2026-12-11',
  'currency': {'code': 'XOF', 'symbol': 'F CFA', 'decimals': 0, 'position': 'after'},
  'terms_version': '1',
  'session_idle_minutes': 15,
  'server_version': '2026.11.0',
  'min_app_version': '',
};

const fullSettings = {
  ...publicSettings,
  'label_format': {'preset_id': 'a4-4', 'columns': 2, 'rows': 2, 'margin_mm': 12, 'gutter_mm': 2.6},
  'lot_code_prefix': 'LC',
  'history_retention_days': 365,
  'support_access': {'open': false, 'until': null, 'reason': ''},
  'updated_at': '2026-12-01T10:00:00+00:00',
};

Map<String, Object?> userJson({
  int id = 1,
  String name = 'Awa Diop',
  String role = 'admin',
  String status = 'active',
  List<String>? permissions,
  List<String>? effective,
  bool hasPassword = true,
}) => {
  'id': id,
  'name': name,
  'email': '${name.split(' ').first.toLowerCase()}@lecarre.test',
  'role': role,
  'status': status,
  'permissions': permissions ?? <String>[],
  'effective_permissions': effective ?? kRoleDefaultPermissions[role] ?? <String>[],
  'has_password': hasPassword,
  'photo_etag': '',
  'terms_accepted': true,
  'created_at': '2026-10-01T09:00:00+00:00',
  'password_set_at': hasPassword ? '2026-10-02T09:00:00+00:00' : null,
};

final accounts = [
  userJson(),
  userJson(id: 2, name: 'Moussa Fall', role: 'econome', status: 'restored'),
  userJson(id: 3, name: 'Fatou Ndiaye with a very long family name', role: 'cook', status: 'pending'),
  userJson(id: 4, name: 'Ibrahima Sy', role: 'cook'),
  userJson(id: 5, name: 'Old Request', role: 'cook', status: 'rejected'),
  userJson(id: 6, name: 'Left Person', role: 'cook', status: 'disabled'),
  userJson(id: 7, name: 'New Person', role: 'cook', status: 'to_restore', hasPassword: false),
];

Map<String, Object?> articleJson(int id, String name, {int quantity = 4, int threshold = 10, String status = 'low_stock'}) => {
  'id': id,
  'name': name,
  'unit': 'portions',
  'category': 1,
  'min_threshold': threshold,
  'storage_location': null,
  'quantity': quantity,
  'status': status,
  'next_expiry': '2026-12-13',
  'open_lots': 1,
  'created_at': '2026-10-01T09:00:00+00:00',
  'updated_at': '2026-12-01T09:00:00+00:00',
};

final articles = [
  articleJson(1, 'Poulet fermier désossé', quantity: 0, status: 'critical'),
  articleJson(2, 'Crème fraîche', status: 'expiring_soon'),
  articleJson(3, 'Riz', quantity: 80, status: 'stable'),
];

const categories = [
  {
    'id': 1, 'name': 'Viandes', 'mode': 'fefo', 'default_threshold': 5, 'critical_threshold': 2,
    'soon_expires_days': 3, 'auto_expiration_days': 5, 'updated_at': '2026-12-01T09:00:00+00:00',
  },
  {
    'id': 2, 'name': 'Épicerie', 'mode': 'standard', 'default_threshold': 10, 'critical_threshold': 3,
    'soon_expires_days': 15, 'auto_expiration_days': null, 'updated_at': '2026-12-01T09:00:00+00:00',
  },
];

const suppliers = [
  {
    'id': 1, 'name': 'Ferme du Lac Rose', 'phone': '+221 77 000 00 00', 'contact': '', 'email': '',
    'is_active': true, 'created_at': '2026-10-01T09:00:00+00:00', 'updated_at': '2026-10-01T09:00:00+00:00',
  },
];

Map<String, Object?> alertJson(int id, String kind, String priority, Map<String, Object?> params, {bool read = false}) => {
  'id': id,
  'kind': kind,
  'priority': priority,
  'article': {'id': 1, 'name': 'Poulet fermier désossé'},
  'lot': kind == 'low_stock' ? null : {'id': 7, 'code': 'LC-261101-7F3K', 'expiry_date': '2026-12-10'},
  'params': params,
  'read': read,
  'created_at': '2026-12-11T06:00:00+00:00',
};

final alerts = [
  alertJson(1, 'expired', 'blocking', {'expiry_date': '2026-12-10', 'quantity': 3}),
  alertJson(2, 'critical_stock', 'urgent', {'quantity': 1, 'critical_threshold': 2}),
  alertJson(3, 'expiring_soon', 'urgent', {'expiry_date': '2026-12-12', 'days_left': 1, 'quantity': 4, 'fefo': true}),
  alertJson(4, 'low_stock', 'attention', {'quantity': 4, 'threshold': 10}, read: true),
  alertJson(5, 'price_change', 'suggestion', {
    'latest': {'supplier': 2, 'supplier_name': 'Marché Sandaga', 'unit_price': '1500.00'},
    'best': {'supplier': 1, 'supplier_name': 'Ferme du Lac Rose', 'unit_price': '1250.00'},
  }),
];

final summary = {
  'today': '2026-12-11',
  'products': 3,
  'by_status': {'critical': 1, 'expired': 0, 'expiring_soon': 1, 'low_stock': 0, 'stable': 1},
  'expiring_today': 1,
  'expiring_tomorrow': 2,
  'unread_alerts': 4,
  'needs_attention': [articles[0], articles[1]],
};

const movement = {
  'id': 11, 'type': 'kitchen_exit', 'article': 1, 'lot': 7, 'quantity': 3,
  'lot_quantity_before': 6, 'lot_quantity_after': 3, 'note': '', 'details': {},
  'user': {'id': 1, 'name': 'Awa Diop'}, 'created_at': '2026-12-11T10:15:00+00:00',
  'article_name': 'Poulet fermier désossé', 'lot_code': 'LC-261101-7F3K',
};

const delivery = {
  'id': 3, 'reference': 'BL-1', 'supplier': 1, 'supplier_name': 'Ferme du Lac Rose',
  'delivered_at': '2026-12-11', 'note': '', 'validated_by': {'id': 1, 'name': 'Awa Diop'},
  'created_at': '2026-12-11T08:00:00+00:00', 'lots': [{'id': 7}, {'id': 8}],
};

Map<String, Object?> page(List<Object?> results, {bool hasNext = false, int number = 1}) =>
    {'results': results, 'count': results.length, 'page': number, 'page_size': 200, 'has_next': hasNext};

/// A token the app can read the lifetime of.
String fakeToken(String name, {int minutes = 30}) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part({'iat': 1000, 'exp': 1000 + minutes * 60, 'jti': name})}.sig';
}

typedef Answer = (int status, Object? body);

class FakeKovo {
  /// Every request received, as "GET /api/path?query".
  final requests = <String>[];
  final bodies = <String, List<String>>{};
  final headers = <http.BaseRequest>[];

  /// "METHOD /path" -> answer; takes precedence over the defaults.
  final routes = <String, Answer Function(http.Request request)>{};

  late final client = MockClient((request) async {
    final path = request.url.path;
    final key = '${request.method} $path';
    requests.add(request.url.hasQuery ? '$key?${request.url.query}' : key);
    (bodies[key] ??= []).add(request.body);
    headers.add(request);
    final (status, body) = (routes[key] ?? _default(key))(request);
    return http.Response.bytes(body == null ? const [] : utf8.encode(jsonEncode(body)), status);
  });

  Answer Function(http.Request) _default(String key) {
    final Object? body = switch (key) {
      'GET /api/health/ready' => {'status': 'ok'},
      'GET /api/system/settings/public/' => publicSettings,
      'POST /api/accounts/login/' => {
        'user': userJson(), 'terms': {'version': '1', 'accepted': true},
        'access': fakeToken('a1'), 'refresh': fakeToken('r1', minutes: 10000),
      },
      'POST /api/accounts/token/refresh/' => {'access': fakeToken('a2')},
      'POST /api/accounts/logout/' => {'detail': 'Logged out', 'code': 'logged_out'},
      'GET /api/accounts/me/' => {'user': userJson(), 'terms': {'version': '1', 'accepted': true}},
      'GET /api/accounts/' => accounts,
      'GET /api/stock/summary/' => summary,
      'GET /api/alerts/' => alerts,
      'POST /api/alerts/read-all/' => {'marked': 4},
      'GET /api/articles/' => {'today': '2026-12-11', 'results': articles},
      'GET /api/categories/' => categories,
      'GET /api/suppliers/' => suppliers,
      'GET /api/movements/' => page([movement]),
      'GET /api/deliveries/' => page([delivery]),
      'GET /api/system/settings/' => fullSettings,
      _ => null,
    };
    return body == null ? (_) => (404, {'detail': 'Not found', 'code': 'not_found'}) : (_) => (200, body);
  }
}

/// A fresh app state talking to a new [FakeKovo].
FakeKovo useFakeKovo() {
  final server = FakeKovo();
  SharedPreferences.setMockInitialValues({});
  forgetAcceptedTermsForTest();
  ApiClient.transport = server.client;
  ApiClient.appVersion = '0.7.54';
  ApiClient.releaseMode = false;
  ApiClient.onTermsRequired = null;
  sessionController.value = null;
  logoutReasonNotifier.value = null;
  updateRequiredNotifier.value = null;
  restaurantNotifier.value = null;
  alertsNotifier.value = const [];
  pendingAccountsNotifier.value = 0;
  PhotoCache.clear();
  return server;
}

void signIn({Map<String, Object?>? user, int tokenMinutes = 30}) {
  sessionController.value = AuthSession(
    accessToken: fakeToken('a1', minutes: tokenMinutes),
    refreshToken: 'refresh-1',
    user: CurrentUser.fromJson(Map<String, dynamic>.from(user ?? userJson())),
  );
}
