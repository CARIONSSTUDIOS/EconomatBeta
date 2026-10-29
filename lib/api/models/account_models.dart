import 'package:economat/api/session.dart';
import 'package:flutter/foundation.dart';

/// Accounts waiting for an admin (top-bar badge): sign-up requests and
/// restored accounts whose new password needs confirming. Refreshed by the
/// dashboard poll, the accounts panel and the settings panel.
final pendingAccountsNotifier = ValueNotifier<int>(0);

/// Statuses an admin has to act on (see [pendingAccountsNotifier]).
const kAwaitingAdminStatuses = {'pending', 'restored'};

/// Answer of the accounts restore (also its dry run, shown before confirming).
class AccountsRestoreResult {
  const AccountsRestoreResult({required this.created, required this.kept, required this.invalid});
  final int created;
  final int kept;
  final int invalid;

  factory AccountsRestoreResult.fromJson(Map<String, dynamic> json) => AccountsRestoreResult(
    created: (json['created'] as num?)?.toInt() ?? 0,
    kept: (json['kept'] as num?)?.toInt() ?? 0,
    invalid: (json['invalid'] as num?)?.toInt() ?? 0,
  );
}

class ManagedUser {
  const ManagedUser({
    required this.id, required this.name, required this.email, required this.role,
    required this.status, required this.permissions, required this.photoUrl,
    this.hasPassword = true, this.passwordSetAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String status; // 'pending' | 'active' | 'rejected' | 'disabled' | 'to_restore' | 'restored'
  final List<String> permissions;
  final String? photoUrl;

  /// false for a restored account whose owner hasn't chosen a password yet.
  final bool hasPassword;

  /// When a restored account's owner chose their new password.
  final DateTime? passwordSetAt;

  bool get awaitsAdmin => kAwaitingAdminStatuses.contains(status);

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
    id: json['id'] as int,
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    status: json['status']?.toString() ?? 'active',
    permissions: (json['permissions'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    photoUrl: json['photo_url']?.toString(),
    hasPassword: json['has_password'] != false,
    passwordSetAt: DateTime.tryParse(json['password_set_at']?.toString() ?? '')?.toLocal(),
  );

  /// Same logic as CurrentUser: an explicit list if not empty; otherwise,
  /// the role's defaults (apps/permissions.py on the server side).
  List<String> get effectivePermissions => permissions.isNotEmpty ? permissions : (kRoleDefaultPermissions[role] ?? const []);
}