import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

/// A product with its stock (computed by the server from its open lots).
class Article {
  const Article({
    required this.id, required this.name, required this.categoryId, required this.unit,
    required this.quantity, required this.minThreshold, required this.status,
    this.storageLocationId, this.nextExpiry, this.openLots = 0,
  });

  final int id;
  final String name;
  final int categoryId;
  final String unit;
  final int quantity;
  final int minThreshold;
  final String status; // critical | expired | expiring_soon | low_stock | stable
  final int? storageLocationId;

  /// The next date a usable lot expires.
  final DateTime? nextExpiry;
  final int openLots;

  factory Article.fromJson(Map<String, dynamic> j) => Article(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    categoryId: j['category'] as int,
    unit: j['unit']?.toString() ?? '',
    quantity: (j['quantity'] as num?)?.toInt() ?? 0,
    minThreshold: (j['min_threshold'] as num?)?.toInt() ?? 0,
    status: j['status']?.toString() ?? 'stable',
    storageLocationId: (j['storage_location'] as num?)?.toInt(),
    nextExpiry: parseCivilDate(j['next_expiry']),
    openLots: (j['open_lots'] as num?)?.toInt() ?? 0,
  );
}

/// GET /api/stock/summary/: the dashboard's counts, in one small answer.
class StockSummary {
  const StockSummary({
    required this.today, required this.products, required this.byStatus,
    required this.expiringToday, required this.expiringTomorrow,
    required this.unreadAlerts, required this.needsAttention,
  });

  final DateTime today;
  final int products;
  final Map<String, int> byStatus;
  final int expiringToday;
  final int expiringTomorrow;
  final int unreadAlerts;
  final List<Article> needsAttention;

  int status(String name) => byStatus[name] ?? 0;

  factory StockSummary.fromJson(Map<String, dynamic> j) => StockSummary(
    today: parseCivilDate(j['today'])!,
    products: (j['products'] as num?)?.toInt() ?? 0,
    byStatus: {
      for (final e in (j['by_status'] as Map? ?? const {}).entries) e.key.toString(): (e.value as num).toInt(),
    },
    expiringToday: (j['expiring_today'] as num?)?.toInt() ?? 0,
    expiringTomorrow: (j['expiring_tomorrow'] as num?)?.toInt() ?? 0,
    unreadAlerts: (j['unread_alerts'] as num?)?.toInt() ?? 0,
    needsAttention: [
      for (final a in j['needs_attention'] as List? ?? const []) Article.fromJson(a as Map<String, dynamic>),
    ],
  );
}

enum AlertKind { criticalStock, lowStock, expired, expiringSoon, priceChange }

/// Most urgent first, as the server sorts them.
enum AlertPriority { blocking, urgent, attention, suggestion }

const _alertKinds = {
  'critical_stock': AlertKind.criticalStock,
  'low_stock': AlertKind.lowStock,
  'expired': AlertKind.expired,
  'expiring_soon': AlertKind.expiringSoon,
  'price_change': AlertKind.priceChange,
};

/// An alert as the server keeps it. It sends no text: the app writes it from
/// [kind] + [params], in its own language.
class StockAlert {
  const StockAlert({
    required this.id, required this.kind, required this.priority,
    required this.articleId, required this.articleName, required this.params, required this.read,
    this.lotCode, this.lotExpiry,
  });

  final int id;
  final AlertKind kind;
  final AlertPriority priority;
  final int articleId;
  final String articleName;
  final String? lotCode;
  final DateTime? lotExpiry;
  final Map<String, dynamic> params;
  final bool read;

  /// Portions concerned: the lot's for an expiry alert, the product's for a
  /// stock alert. null for a price suggestion.
  int? get quantity => (params['quantity'] as num?)?.toInt();

  StockAlert asRead() => StockAlert(
    id: id, kind: kind, priority: priority, articleId: articleId, articleName: articleName,
    lotCode: lotCode, lotExpiry: lotExpiry, params: params, read: true,
  );

  /// Throws on a kind this version doesn't know: the row is then skipped.
  factory StockAlert.fromJson(Map<String, dynamic> j) {
    final article = j['article'] as Map<String, dynamic>;
    final lot = j['lot'] as Map<String, dynamic>?;
    return StockAlert(
      id: j['id'] as int,
      kind: _alertKinds[j['kind']]!,
      priority: AlertPriority.values.byName(j['priority'] as String),
      articleId: article['id'] as int,
      articleName: article['name']?.toString() ?? '',
      lotCode: lot?['code']?.toString(),
      lotExpiry: parseCivilDate(lot?['expiry_date']),
      params: j['params'] as Map<String, dynamic>? ?? const {},
      read: j['read'] == true,
    );
  }
}

/// Latest alerts. The bell badge listens to it and counts the unread ones;
/// refreshed by the dashboard poll and by the alerts panel.
final alertsNotifier = ValueNotifier<List<StockAlert>>(const []);

/// A history line (GET /api/movements/, needs `view_history`).
class MovementItem {
  const MovementItem({
    required this.id, required this.articleId, required this.articleName,
    required this.type, required this.quantity, required this.createdAt,
    this.lotId, this.lotCode, this.userId, this.userName = '', this.note = '',
    this.details = const {}, this.before, this.after,
  });

  final int id;
  final int articleId;
  final String articleName;
  final String type; // entry | kitchen_exit | loss | deletion | correction
  final int quantity;
  final DateTime createdAt;
  final int? lotId;
  final String? lotCode;
  final int? userId;
  final String userName;
  final String note;
  final Map<String, dynamic> details;

  /// The lot's quantity before and after.
  final int? before;
  final int? after;

  /// The web had deleted this line's lot: it can't be named.
  bool get lotUnknown => details['from_web'] == 'deleted_lot';

  /// What the line did to the stock: "-3", "+12".
  String get signedQuantity => switch (type) {
    'entry' => '+$quantity',
    'correction' => (after ?? 0) < (before ?? 0) ? '-$quantity' : '+$quantity',
    _ => '-$quantity',
  };

  factory MovementItem.fromJson(Map<String, dynamic> j) {
    final user = j['user'] as Map? ?? const {};
    return MovementItem(
      id: j['id'] as int,
      articleId: j['article'] as int,
      articleName: j['article_name']?.toString() ?? '',
      type: j['type']?.toString() ?? '',
      quantity: (j['quantity'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      lotId: (j['lot'] as num?)?.toInt(),
      lotCode: j['lot_code']?.toString(),
      userId: (user['id'] as num?)?.toInt(),
      userName: user['name']?.toString() ?? '',
      note: j['note']?.toString() ?? '',
      details: j['details'] is Map ? Map<String, dynamic>.from(j['details'] as Map) : const {},
      before: (j['lot_quantity_before'] as num?)?.toInt(),
      after: (j['lot_quantity_after'] as num?)?.toInt(),
    );
  }
}

class DeliveryItem {
  const DeliveryItem({required this.id, required this.lotCount});

  final int id;

  /// One line = one lot created.
  final int lotCount;

  factory DeliveryItem.fromJson(Map<String, dynamic> j) => DeliveryItem(
    id: j['id'] as int,
    lotCount: (j['lots'] as List?)?.length ?? 0,
  );
}

class ActivityItem {
  const ActivityItem({required this.type, required this.detail, required this.time});

  final String type;
  final String detail;
  final DateTime time;
}

class CategoryStat {
  const CategoryStat({required this.name, required this.mode, required this.articleCount, this.autoExpirationDays});

  final String name;
  final String mode;
  final int articleCount;
  final int? autoExpirationDays;
}

enum StockCoverage { ok, watch, critical }
enum ScanMode { available, restricted }
enum AccountsStatus { upToDate, actionNeeded, unknown }

class DashboardData {
  const DashboardData({
    required this.summary, required this.alerts,
    required this.deliveries, required this.exits,
    required this.stockCoverage, required this.accountsStatus, required this.scanMode,
    required this.recentActivity, required this.categoryStats,
    this.priorityAlert, this.priorityArticle,
  });

  final StockSummary summary;

  /// Same list as the alerts panel and the bell badge.
  final List<StockAlert> alerts;

  /// Today's deliveries; null without the `validate_deliveries` right.
  final List<DeliveryItem>? deliveries;

  /// Today's kitchen exits and losses; null without the `view_history` right.
  final List<MovementItem>? exits;

  final StockCoverage stockCoverage;
  final AccountsStatus accountsStatus;
  final ScanMode scanMode;

  /// null without the `view_history` right.
  final List<ActivityItem>? recentActivity;
  final List<CategoryStat> categoryStats;

  /// The most urgent alert, and its product.
  final StockAlert? priorityAlert;
  final Article? priorityArticle;

  int get stockAlertCount => summary.status('critical') + summary.status('low_stock');
  int get urgentAlertCount =>
      alerts.where((a) => a.priority == AlertPriority.blocking || a.priority == AlertPriority.urgent).length;
  int get lotsCreatedToday => (deliveries ?? const []).fold(0, (sum, d) => sum + d.lotCount);
  int get lossesToday => (exits ?? const []).where((m) => m.type == 'loss').length;
  int get unitsOutToday => (exits ?? const []).fold(0, (sum, m) => sum + m.quantity.abs());

  /// The alert the "operational priority" card is about.
  static StockAlert? priorityOf(List<StockAlert> alerts) {
    for (final a in alerts) {
      if (a.priority != AlertPriority.suggestion) return a;
    }
    return null;
  }

  factory DashboardData.build({
    required CurrentUser user,
    required StockSummary summary,
    required List<StockAlert> alerts,
    required List<CategoryRules> categories,
    required List<Article> articles,
    required List<MovementItem>? recent,
    required List<MovementItem>? exits,
    required List<DeliveryItem>? deliveries,
    required int pendingAccounts,
    Article? priorityArticle,
  }) {
    final unitOf = {for (final a in articles) a.id: a.unit};
    return DashboardData(
      summary: summary,
      alerts: alerts,
      deliveries: deliveries,
      exits: exits,
      stockCoverage: alerts.any((a) => a.priority == AlertPriority.blocking)
          ? StockCoverage.critical
          : (alerts.any((a) => a.priority != AlertPriority.suggestion) ? StockCoverage.watch : StockCoverage.ok),
      accountsStatus: user.isAdmin
          ? (pendingAccounts > 0 ? AccountsStatus.actionNeeded : AccountsStatus.upToDate)
          : AccountsStatus.unknown,
      scanMode: user.hasAnyPermission(const ['edit_stock']) ? ScanMode.available : ScanMode.restricted,
      recentActivity: recent == null
          ? null
          : [
              for (final m in recent)
                ActivityItem(
                  type: m.type,
                  detail: '${m.articleName}, ${m.quantity} ${unitOf[m.articleId] ?? ''}'.trim(),
                  time: m.createdAt,
                ),
            ],
      categoryStats: [
        for (final c in categories)
          CategoryStat(
            name: c.name,
            mode: c.mode,
            articleCount: articles.where((a) => a.categoryId == c.id).length,
            autoExpirationDays: c.autoExpirationDays,
          ),
      ],
      priorityAlert: priorityOf(alerts),
      priorityArticle: priorityArticle,
    );
  }
}