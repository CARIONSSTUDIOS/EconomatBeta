import 'package:economat/api/session.dart';
import 'package:flutter/foundation.dart';

/// Pending account requests (top-bar badge). Refreshed by the dashboard poll,
/// the accounts panel and the settings panel (database reset).
final pendingAccountsNotifier = ValueNotifier<int>(0);

class ManagedUser {
  const ManagedUser({
    required this.id, required this.name, required this.email, required this.role,
    required this.status, required this.permissions, required this.photoUrl,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String status; // 'pending' | 'active' | 'rejected' | 'disabled'
  final List<String> permissions;
  final String? photoUrl;

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
    id: json['id'] as int,
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    status: json['status']?.toString() ?? 'active',
    permissions: (json['permissions'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    photoUrl: json['photo_url']?.toString(),
  );

  /// Same logic as CurrentUser: an explicit list if not empty; otherwise,
  /// the role's defaults (apps/permissions.py on the server side).
  List<String> get effectivePermissions => permissions.isNotEmpty ? permissions : (kRoleDefaultPermissions[role] ?? const []);
}