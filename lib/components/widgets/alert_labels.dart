import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Texts and colors shared by the dashboard and the alerts panel
/// (web: t(alert.type), t(alert.priority), tm(alert.message), actionLabel()).

String alertTypeLabel(AppLocalizations t, AlertKind kind) => switch (kind) {
  AlertKind.criticalStock => t.alertTypeCritical,
  AlertKind.lowStock => t.alertTypeLowStock,
  AlertKind.expired => t.expiredProduct,
  AlertKind.expiringSoon => t.expiringSoon,
  AlertKind.priceChange => t.alertTypePriceChange,
};

String alertPriorityLabel(AppLocalizations t, AlertPriority priority) => switch (priority) {
  AlertPriority.blocking => t.tabBlocking,
  AlertPriority.urgent => t.tabUrgent,
  AlertPriority.attention => t.tabAttention,
  AlertPriority.suggestion => t.tabSuggestion,
};

/// The server sends `kind` + `params`; the sentence is written here.
String alertMessage(AppLocalizations t, StockAlert alert) {
  final code = alert.lotCode ?? '';
  switch (alert.kind) {
    case AlertKind.criticalStock:
      return t.alertMsgBelowCritical(alert.articleName);
    case AlertKind.lowStock:
      return t.alertMsgNearThreshold(alert.articleName);
    case AlertKind.expired:
      return t.alertMsgExpired(code);
    case AlertKind.expiringSoon:
      return alert.params['fefo'] == true ? t.alertMsgFefoFirst : t.alertMsgExpiresSoon(code);
    case AlertKind.priceChange:
      final currency = restaurantNotifier.value?.currency ?? const Currency();
      final best = alert.params['best'] as Map? ?? const {};
      final latest = alert.params['latest'] as Map? ?? const {};
      return t.alertMsgPriceChange(
        best['supplier_name']?.toString() ?? '', currency.format(best['unit_price'], t.localeName),
        latest['supplier_name']?.toString() ?? '', currency.format(latest['unit_price'], t.localeName),
      );
  }
}

/// Web actionLabel(): what to do with this alert.
String alertActionLabel(AppLocalizations t, AlertKind kind) => switch (kind) {
  AlertKind.expired => t.alertActionBlock,
  AlertKind.expiringSoon => t.alertActionFefo,
  AlertKind.criticalStock => t.alertActionHandle,
  AlertKind.lowStock => t.alertActionPlan,
  AlertKind.priceChange => t.alertActionCompare,
};

/// Web priorityBar: blocking = ink, urgent = muted, attention = faint.
Color alertPriorityColor(AlertPriority priority) => switch (priority) {
  AlertPriority.blocking => kInk,
  AlertPriority.urgent => kMuted,
  AlertPriority.attention => kFaint,
  AlertPriority.suggestion => kLine,
};

/// Web formatDate(): "27 oct. 2026" / "Oct 27, 2026".
String formatDay(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
/// "28 oct., 11:30".
String formatDayTime(BuildContext context, DateTime time) {
  final locale = Localizations.localeOf(context).toString();
  return '${DateFormat.MMMd(locale).format(time)}, ${DateFormat.Hm(locale).format(time)}';
}

/// The history's five types.
String movementTypeLabel(AppLocalizations t, String type) => switch (type) {
  'entry' => t.typeEntry,
  'kitchen_exit' => t.typeExit,
  'loss' => t.typeLoss,
  'deletion' => t.typeDeletion,
  'correction' => t.typeCorrection,
  _ => type,
};

/// Web getCategoryRuleLabel(): FEFO strict / J+N / Standard.
String categoryRuleLabel(AppLocalizations t, CategoryRules category) => category.mode == 'fefo'
    ? t.modeFefoStrict
    : (category.autoExpirationDays ?? 0) > 0 ? t.ruleAutoExpiry(category.autoExpirationDays!) : t.categoryModeStandard;