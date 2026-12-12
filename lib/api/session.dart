import 'dart:convert';

import 'package:flutter/foundation.dart';

/// The rights the server knows (kovo: server/apps/accounts/permissions.py).
const kAllAppPermissions = [
  'manage_users', 'approve_accounts', 'edit_stock', 'edit_lots',
  'edit_thresholds', 'edit_expiration_dates', 'validate_deliveries',
  'view_all_alerts', 'manage_categories', 'view_history', 'view_prices',
];

/// What each role gets when its account has no list of its own. Only used to
/// pre-tick the rights editor: what someone may do always comes from the
/// server (`effective_permissions`).
const kRoleDefaultPermissions = <String, List<String>> {
  'admin': kAllAppPermissions,
  'econome': [
    'edit_stock', 'edit_lots', 'edit_thresholds', 'edit_expiration_dates',
    'validate_deliveries', 'view_all_alerts', 'manage_categories', 'view_history',
    'view_prices',
  ],
  'cook': ['edit_stock'],
};

List<String> stringList(Object? value) => value is List ? [for (final v in value) v.toString()] : const [];

class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.effectivePermissions,
    this.photoEtag = '',
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String status;

  /// Worked out by the server (role defaults, implied rights).
  final List<String> effectivePermissions;

  /// Changes with the photo; empty when there is none.
  final String photoEtag;

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: json['id'] as int,
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    status: json['status']?.toString() ?? 'active',
    effectivePermissions: stringList(json['effective_permissions']),
    photoEtag: json['photo_etag']?.toString() ?? '',
  );

  bool get isAdmin => role == 'admin';

  bool hasAnyPermission(List<String> wanted) => isAdmin || wanted.any(effectivePermissions.contains);

  CurrentUser withPhotoEtag(String etag) => CurrentUser(
    id: id, name: name, email: email, role: role, status: status,
    effectivePermissions: effectivePermissions, photoEtag: etag,
  );
}

/// How long an access token lives (`exp - iat`), or null if it can't be read.
/// Counting from the moment it arrives avoids trusting the device's clock to
/// agree with the server's.{
Duration? tokenLifetime(String token) {
  try {
    final payload = token.split('.')[1];
    final json = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(payload)))) as Map;
    return Duration(seconds: (json['exp'] as num).toInt() - (json['iat'] as num).toInt());
  } catch (_) {
    return null;
  }
}

class AuthSession {
  AuthSession({required this.accessToken, required this.refreshToken, required this.user, DateTime? accessExpiresAt})
      : accessExpiresAt = accessExpiresAt ?? _expiryOf(accessToken);
  
  final String accessToken;
  final String refreshToken;
  final CurrentUser user;

  /// null when the token doesn't say: it is then renewed on the first 401.
  final DateTime? accessExpiresAt;

  static DateTime? _expiryOf(String token) {
    final lifetime = tokenLifetime(token);
    return lifetime == null ? null : DateTime.now().add(lifetime);
  }

  bool expiresWithin(Duration margin) =>
      accessExpiresAt != null && DateTime.now().add(margin).isAfter(accessExpiresAt!);

  /// A new [accessToken] gets its own expiry.
  AuthSession copyWith({String? accessToken, String? refreshToken, CurrentUser? user}) => AuthSession(
    accessToken: accessToken ?? this.accessToken,
    refreshToken: refreshToken ?? this.refreshToken,
    user: user ?? this.user,
    accessExpiresAt: accessToken == null ? accessExpiresAt : null,
  );
}

/// Unique app session. null = disconnected. A voluntary logout and a session
/// the server ended (signed in elsewhere, idle, account disabled) both go
/// through `sessionController.value = null`.
final sessionController = ValueNotifier<AuthSession?>(null);

/// Why the user was sent back to the login screen (shown there as a notice,
/// like the web's `authNotice`). null = voluntary logout, nothing to say.
enum LogoutReason { inactivity, sessionExpired }

/// Set just BEFORE `sessionController.value = null`; read and cleared by the login form.
final logoutReasonNotifier = ValueNotifier<LogoutReason?>(null);