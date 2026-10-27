import 'package:economat/api/stock_rules.dart';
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
};

String alertPriorityLabel(AppLocalizations t, AlertPriority priority) => switch (priority) {
  AlertPriority.blocking => t.tabBlocking,
  AlertPriority.urgent => t.tabUrgent,
  AlertPriority.attention => t.tabAttention,
};

String alertMessage(AppLocalizations t, StockAlert alert) {
  final code = alert.batch?.displayCode ?? '';
  return switch (alert.message) {
    AlertMessage.belowCritical => t.alertMsgBelowCritical(alert.article.name),
    AlertMessage.activateNextLot => t.alertMsgActivateNextLot,
    AlertMessage.nearThreshold => t.alertMsgNearThreshold(alert.article.name),
    AlertMessage.expiredBlocked => t.alertMsgExpired(code),
    AlertMessage.fefoFirst => t.alertMsgFefoFirst,
    AlertMessage.expiresSoon => t.alertMsgExpiresSoon(code),
  };
}

/// Web actionLabel(): what to do with this alert.
String alertActionLabel(AppLocalizations t, AlertKind kind) => switch (kind) {
  AlertKind.expired => t.alertActionBlock,
  AlertKind.expiringSoon => t.alertActionFefo,
  AlertKind.criticalStock => t.alertActionHandle,
  AlertKind.lowStock => t.alertActionPlan,
};

/// Web priorityBar: blocking = ink, urgent = muted, attention = faint.
Color alertPriorityColor(AlertPriority priority) => switch (priority) {
  AlertPriority.blocking => kInk,
  AlertPriority.urgent => kMuted,
  AlertPriority.attention => kFaint,
};

/// Web formatDate(): "27 oct. 2026" / "Oct 27, 2026".
String formatDay(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
