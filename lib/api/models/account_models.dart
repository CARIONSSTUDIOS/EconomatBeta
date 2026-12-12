import 'package:economat/api/session.dart';
import 'package:flutter/foundation.dart';

/// Accounts waiting for an admin (top-bar badge): sign-up requests and
/// accounts whose chosen password needs confirming. Refreshed by the
/// dashboard poll, the accounts panel and the settings panel.
final pendingAccountsNotifier = ValueNotifier<int>(0);

/// Statuses an admin has to act on (see [pendingAccountsNotifier]).
const kAwaitingAdminStatuses = {'pending', 'restored'};

class ManagedUser {
  const ManagedUser({
    required this.id, required this.name, required this.email, required this.role,
    required this.status, required this.permissions, required this.effectivePermissions,
    this.photoEtag = '', this.hasPassword = true, this.passwordSetAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String status; // 'pending' | 'active' | 'rejected' | 'disabled' | 'to_restore' | 'restored'

  /// The account's own list. Empty means "the role's defaults".
  final List<String> permissions;

  /// What the server grants: shown and ticked in the rights editor.
  final List<String> effectivePermissions;
  final String photoEtag;

  /// false while the owner hasn't chosen a password.
  final bool hasPassword;

  /// When the owner chose it.
  final DateTime? passwordSetAt;

  bool get awaitsAdmin => kAwaitingAdminStatuses.contains(status);

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
    id: json['id'] as int,
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    status: json['status']?.toString() ?? 'active',
    permissions: stringList(json['permissions']),
    effectivePermissions: stringList(json['effective_permissions']),
    photoEtag: json['photo_etag']?.toString() ?? '',
    hasPassword: json['has_password'] != false,
    passwordSetAt: DateTime.tryParse(json['password_set_at']?.toString() ?? '')?.toLocal(),
  );
}