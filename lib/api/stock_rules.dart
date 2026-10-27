import 'package:economat/api/models/dashboard_models.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

/// Dart port of the web's src/lib/stock-engine.ts (getProductStatus +
/// generateStockAlerts). Keep both in sync: the web and the app must show the
/// same alerts for the same database. The rules come from the category
/// settings (critical level, "expires soon" days, mode).

enum StockStatus { critical, expired, expiringSoon, lowStock, stable }

enum AlertKind { criticalStock, lowStock, expired, expiringSoon }

enum AlertPriority { blocking, urgent, attention }

enum AlertMessage { belowCritical, activateNextLot, nearThreshold, expiredBlocked, fefoFirst, expiresSoon }

class StockAlert {
  const StockAlert({
    required this.kind,
    required this.priority,
    required this.message,
    required this.article,
    required this.productQuantity,
    this.batch,
  });

  final AlertKind kind;
  final AlertPriority priority;
  final AlertMessage message;
  final Article article;

  /// Batch concerned (expiry alerts) or first usable batch (stock alerts).
  final Batch? batch;

  /// Remaining quantity over all the article's batches (web: product.quantity).
  final int productQuantity;
}

/// Latest computed alerts. The bell badge listens to it (web: alerts.length);
/// refreshed by the dashboard poll and by the alerts panel.
final stockAlertsNotifier = ValueNotifier<List<StockAlert>>(const []);

const _statusPriority = {
  StockStatus.critical: 0,
  StockStatus.expired: 1,
  StockStatus.expiringSoon: 2,
  StockStatus.lowStock: 3,
  StockStatus.stable: 4,
};

const _alertPriorityOrder = {
  AlertPriority.blocking: 0,
  AlertPriority.urgent: 1,
  AlertPriority.attention: 2,
};

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole days from [from] to [to] (calendar days, DST-safe).
int daysBetween(DateTime from, DateTime to) => (_day(to).difference(_day(from)).inHours / 24).round();

bool isBatchExpired(Batch batch, DateTime today) => batch.expiryDate != null && _day(batch.expiryDate!).isBefore(_day(today));

int remainingQuantity(List<Batch> batches) => batches.where((b) => b.quantity > 0).fold(0, (sum, b) => sum + b.quantity);

DateTime? _nextExpiration(List<Batch> batches) {
  final dates = [for (final b in batches) if (b.quantity > 0 && b.expiryDate != null) b.expiryDate!]..sort();
  return dates.isEmpty ? null : dates.first;
}

StockStatus productStatus(Article article, List<Batch> batches, Category? category, DateTime today) {
  final total = remainingQuantity(batches);
  final hasExpiredOpenBatch = batches.any((b) => b.quantity > 0 && isBatchExpired(b, today));
  final criticalThreshold = category?.criticalThreshold ?? (article.minThreshold / 2).ceil();

  if (hasExpiredOpenBatch) return StockStatus.expired;
  if (total <= criticalThreshold) return StockStatus.critical;

  final next = _nextExpiration(batches);
  if (next != null && category != null) {
    final days = daysBetween(today, next);
    if (days >= 0 && days <= category.soonExpiresDays) return StockStatus.expiringSoon;
  }

  if (total <= article.minThreshold) return StockStatus.lowStock;
  return StockStatus.stable;
}

/// First batch still usable (not empty, not expired), earliest expiry first.
Batch? _firstUsefulBatch(List<Batch> batches, DateTime today) {
  final usable = batches.where((b) => b.quantity > 0 && !isBatchExpired(b, today)).toList()
    ..sort((a, b) {
      if (a.expiryDate == null) return b.expiryDate == null ? 0 : 1;
      if (b.expiryDate == null) return -1;
      return a.expiryDate!.compareTo(b.expiryDate!);
    });
  return usable.isEmpty ? null : usable.first;
}

List<StockAlert> generateStockAlerts({
  required List<Article> articles,
  required List<Batch> batches,
  required List<Category> categories,
  DateTime? today,
}) {
  final now = _day(today ?? DateTime.now());
  final categoryById = {for (final c in categories) c.id: c};
  final batchesByArticle = <int, List<Batch>>{};
  for (final b in batches) {
    (batchesByArticle[b.articleId] ??= []).add(b);
  }

  final alerts = <StockAlert>[];
  final statusByArticle = <int, StockStatus>{};

  for (final article in articles) {
    final category = categoryById[article.categoryId];
    final lots = batchesByArticle[article.id] ?? const <Batch>[];
    final total = remainingQuantity(lots);
    final status = productStatus(article, lots, category, now);
    statusByArticle[article.id] = status;
    final useful = _firstUsefulBatch(lots, now);

    if (status == StockStatus.critical) {
      alerts.add(StockAlert(
        kind: AlertKind.criticalStock,
        priority: total == 0 ? AlertPriority.blocking : AlertPriority.urgent,
        message: AlertMessage.belowCritical,
        article: article,
        batch: useful,
        productQuantity: total,
      ));
    } else if (status == StockStatus.lowStock) {
      alerts.add(StockAlert(
        kind: AlertKind.lowStock,
        priority: AlertPriority.attention,
        message: category?.mode == 'multi_lots' ? AlertMessage.activateNextLot : AlertMessage.nearThreshold,
        article: article,
        batch: useful,
        productQuantity: total,
      ));
    }

    for (final lot in lots) {
      if (lot.quantity <= 0) continue;

      if (isBatchExpired(lot, now)) {
        alerts.add(StockAlert(
          kind: AlertKind.expired,
          priority: AlertPriority.blocking,
          message: AlertMessage.expiredBlocked,
          article: article,
          batch: lot,
          productQuantity: total,
        ));
        continue;
      }

      if (category == null || lot.expiryDate == null) continue;
      final days = daysBetween(now, lot.expiryDate!);
      if (days >= 0 && days <= category.soonExpiresDays) {
        alerts.add(StockAlert(
          kind: AlertKind.expiringSoon,
          priority: days <= 1 ? AlertPriority.urgent : AlertPriority.attention,
          message: category.mode == 'fefo' ? AlertMessage.fefoFirst : AlertMessage.expiresSoon,
          article: article,
          batch: lot,
          productQuantity: total,
        ));
      }
    }
  }

  alerts.sort((a, b) {
    final byPriority = _alertPriorityOrder[a.priority]!.compareTo(_alertPriorityOrder[b.priority]!);
    if (byPriority != 0) return byPriority;
    final byStatus = _statusPriority[statusByArticle[a.article.id]]!.compareTo(_statusPriority[statusByArticle[b.article.id]]!);
    if (byStatus != 0) return byStatus;
    return a.article.name.toLowerCase().compareTo(b.article.name.toLowerCase());
  });
  return alerts;
}
