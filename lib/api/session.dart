import 'package:flutter/foundation.dart';

/// Exact copy of apps/permissions.py server's side, to be able to decide
/// UI side (ex: "Scan mode") without network call. Keeps the two tables synchronised.
const kAllAppPermissions = [
  'manage_users', 'approve_accounts', 'edit_stock', 'edit_lots',
  'edit_thresholds', 'edit_expiration_dates', 'validate_deliveries',
  'activate_lot', 'view_all_alerts', 'manage_categories',
];

const kRoleDefaultPermissions = <String, List<String>> {
  'admin': kAllAppPermissions,
  'econome': [
    'edit_stock', 'edit_lots', 'edit_thresholds', 'edit_expiration_dates',
    'validate_deliveries', 'activate_lot', 'view_all_alerts', 'manage_categories',
  ],
  'cook': ['edit_stock', 'activate_lot'],
};

class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.permissions,
    this.photoUrl,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String status;  // 'pending' | 'active' | 'rejected' | 'disabled'
  final List<String> permissions;
  final String? photoUrl;

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: json['id'] as int,
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    status: json['status']?.toString() ?? 'active',
    permissions: (json['permissions'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    photoUrl: json['photo_url']?.toString(),
  );

  bool get isAdmin => role == 'admin';

  List<String> get effectivePermissions => permissions.isNotEmpty ? permissions : (kRoleDefaultPermissions[role] ?? const []);

  bool hasAnyPermission(List<String> wanted) {
    if (isAdmin) return true;
    final held = effectivePermissions;
    return wanted.any(held.contains);
  }
}

class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.user});
  final String accessToken;
  final String refreshToken;
  final CurrentUser user;
}

/// Unique app session. null = disconnected.
/// (wanted disconnexion or unvalidated session server's side
/// because it has been resumed on another device,goes through `sessionController.value = null`.
final sessionController = ValueNotifier<AuthSession?>(null);

/// Why the user was sent back to the login screen (shown there as a notice,
/// like the web's `authNotice`). null = voluntary logout, nothing to say.
enum LogoutReason { inactivity, sessionExpired }

/// Set just BEFORE `sessionController.value = null`; read and cleared by the login form.
final logoutReasonNotifier = ValueNotifier<LogoutReason?>(null);