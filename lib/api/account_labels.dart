import 'package:economat/l10n/app_localizations.dart';

/// Display names for the server's role and status values, shared by every
/// screen (they used to be copied in four files). Same idea as
/// permission_labels.dart.

String roleLabel(AppLocalizations t, String role) => switch (role) {
  'admin' => t.roleAdmin,
  'econome' => t.roleSteward,
  'cook' => t.roleCook,
  _ => role,
};

String statusLabel(AppLocalizations t, String status) => switch (status) {
  'active' => t.statusActive,
  'pending' => t.statusPending,
  'rejected' => t.statusRejected,
  'disabled' => t.statusDisabled,
  'to_restore' => t.statusToRestore,
  'restored' => t.statusRestored,
  _ => status,
};