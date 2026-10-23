import 'package:economat/l10n/app_localizations.dart';

String permissionLabel(AppLocalizations t, String key) => switch (key) {
  'edit_stock' => t.permEditStock,
  'edit_lots' => t.permEditLots,
  'edit_thresholds' => t.permEditThresholds,
  'edit_expiration_dates' => t.permEditExpirationDates,
  'validate_deliveries' => t.permValidateDeliveries,
  'activate_lot' => t.permActivateLot,
  'manage_categories' => t.permManageCategories,
  'view_all_alerts' => t.permViewAllAlerts,
  'manage_users' => t.permManageUsers,
  'approve_accounts' => t.permApproveAccounts,
  _ => key,
};