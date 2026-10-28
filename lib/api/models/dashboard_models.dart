import 'package:economat/api/session.dart';
import 'package:economat/api/stock_rules.dart';

class Article {
  const Article ({
    required this.id, required this.name, required this.categoryId,
    required this.unit, required this.stockQuantity, required this.minThreshold,
    required this.shelfLifeDays,
  });

  final int id;
  final String name;
  final int categoryId;
  final String unit;
  final int stockQuantity;
  final int minThreshold;
  final int shelfLifeDays;

  factory Article.fromJson(Map<String, dynamic> j) => Article(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    categoryId: j['category'] as int,
    unit: j['unit']?.toString() ?? '',
    stockQuantity: j['stock_quantity'] as int? ?? 0,
    minThreshold: j['min_threshold'] as int? ?? 0,
    shelfLifeDays: j['shelf_life_days'] as int? ?? 7,
  );
}

/// Category + the rules the alert engine needs (stock_rules.dart).
class Category {
  const Category({
    required this.id, required this.name, required this.mode,
    required this.criticalThreshold, required this.soonExpiresDays,
    this.autoExpirationDays,
  });
  final int id;
  final String name;
  final String mode; // 'standard' | 'fefo' | 'multi_lots'
  final int criticalThreshold;
  final int soonExpiresDays;
  final int? autoExpirationDays;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    mode: j['mode']?.toString() ?? 'standard',
    criticalThreshold: (j['critical_threshold'] as num?)?.toInt() ?? 0,
    soonExpiresDays: (j['soon_expires_days'] as num?)?.toInt() ?? 0,
    autoExpirationDays: (j['auto_expiration_days'] as num?)?.toInt(),
  );
}

/// "YYYY-MM-DD" (a datetime string is cut to its date). null if unreadable.
DateTime? _parseCivilDate(String? s) {
  if (s == null || s.length < 10) return null;
  final p = s.substring(0, 10).split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

class Batch {
  const Batch ({
    required this.id, required this.articleId, required this.quantity,
    required this.code, required this.expiryDate, required this.receivedAt,
  });

  final int id;
  final int articleId;
  final int quantity;
  final String? code;
  final DateTime? expiryDate;
  final DateTime receivedAt;

  /// Same fallback as the web (mapBatchToLot): printed QR labels use it.
  String get displayCode => (code == null || code!.isEmpty) ? 'LC-$id' : code!;

  factory Batch.fromJson(Map<String, dynamic> j) => Batch(
    id: j['id'] as int,
    articleId: j['article'] as int,
    quantity: j['quantity'] as int? ?? 0,
    code: j['code']?.toString(),
    expiryDate: _parseCivilDate(j['expiry_date']?.toString()),
    receivedAt: _parseCivilDate(j['received_at']?.toString()) ?? DateTime.now(),
  );
}

class MovementItem {
  const MovementItem ({
    required this.id, required this.articleId, required this.type,
    required this.quantity, required this.createdAt,
  });

  final int id;
  final int articleId;
  final String type; // entry | kitchen_exit | loss | deletion | activation | correction
  final int quantity;
  final DateTime createdAt;

  factory MovementItem.fromJson(Map<String, dynamic> j) => MovementItem(
    id: j['id'] as int,
    articleId: j['article'] as int,
    type: j['type']?.toString() ?? '',
    quantity: j['quantity'] as int? ?? 0,
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  );
}

class DeliveryItem {
  const DeliveryItem ({
    required this.id, required this.status, required this.createdAt,
    required this.deliveredAt, required this.lineCount,
  });

  final int id;
  final String status;
  final DateTime createdAt;
  final DateTime? deliveredAt;

  /// One line = one batch created (web: "N lots créés").
  final int lineCount;

  factory DeliveryItem.fromJson(Map<String, dynamic> j) => DeliveryItem(
    id: j['id'] as int,
    status: j['status']?.toString() ?? '',
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
    deliveredAt: _parseCivilDate(j['delivered_at']?.toString()),
    lineCount: (j['lines'] as List?)?.length ?? 0,
  );
}

bool _isToday(DateTime d) {
  final now = DateTime.now();
  return d.year == now.year && d.month == now.month && d.day == now.day;
}

class ActivityItem {
  const ActivityItem ({required this.type, required this.detail, required this.time});

  final String type;
  final String detail;
  final DateTime time;
}

class CategoryStat {
  const CategoryStat ({required this.name, required this.mode, required this.articleCount, this.autoExpirationDays});

  final String name;
  final String mode;
  final int articleCount;
  final int? autoExpirationDays;
}

enum StockCoverage { ok, watch, critical }
enum ScanMode { available, restricted }
enum AccountsStatus { upToDate, actionNeeded, unknown }

class DashboardData {
  const DashboardData ({
    required this.alerts,
    required this.stockAlertCount, required this.urgentAlertCount,
    required this.deliveriesToday, required this.lotsCreatedToday,
    required this.scansToday, required this.activationsToday, required this.outboundUnitsToday,
    required this.stockCoverage, required this.accountsStatus, required this.scanMode,
    required this.recentActivity, required this.categoryStats,
  });

  /// Same list as the alerts panel and the bell badge (web: generateStockAlerts).
  final List<StockAlert> alerts;
  final int stockAlertCount;   // critical + low stock (web: "Alertes seuil")
  final int urgentAlertCount;  // urgent + blocking, any kind
  final int deliveriesToday;
  final int lotsCreatedToday;
  final int scansToday;        // activations + exits (web: Activation + Sortie)
  final int activationsToday;
  final int outboundUnitsToday;
  final StockCoverage stockCoverage;
  final AccountsStatus accountsStatus;
  final ScanMode scanMode;
  final List<ActivityItem> recentActivity;
  final List<CategoryStat> categoryStats;

  StockAlert? get topPriority => alerts.isEmpty ? null : alerts.first;

  factory DashboardData.build ({
    required CurrentUser user,
    required List<Article> articles,
    required List<Category> categories,
    required List<Batch> batches,
    required List<MovementItem> movements,
    required List<DeliveryItem> deliveries,
    required int pendingAccounts,
  }) {
    final articleById = { for (final a in articles) a.id: a };

    final alerts = generateStockAlerts(articles: articles, batches: batches, categories: categories);
    final stockAlerts = alerts.where((a) => a.kind == AlertKind.criticalStock || a.kind == AlertKind.lowStock).length;
    final urgentAlerts = alerts.where((a) => a.priority != AlertPriority.attention).length;

    final todaysDeliveries = deliveries.where((d) => _isToday(d.deliveredAt ?? d.createdAt)).toList();
    final lotsCreated = todaysDeliveries.fold<int>(0, (sum, d) => sum + d.lineCount);

    // Web maps kitchen_exit AND loss to "Sortie".
    bool isExit(MovementItem m) => m.type == 'kitchen_exit' || m.type == 'loss';
    final movementsToday = movements.where((m) => _isToday(m.createdAt)).toList();
    final activations = movementsToday.where((m) => m.type == 'activation').length;
    final exits = movementsToday.where(isExit).toList();
    final outboundToday = exits.fold<int>(0, (sum, m) => sum + m.quantity.abs());

    final sortedMovements = [...movements]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recentActivity = sortedMovements.take(6).map((m) {
      final article = articleById[m.articleId];
      return ActivityItem(
        type: m.type,
        detail: '${article?.name ?? '-'}, ${m.quantity} ${article?.unit ?? ''}',
        time: m.createdAt,
      );
    }).toList();

    final categoryStats = categories.map((c) {
      final count = articles.where((a) => a.categoryId == c.id).length;
      return CategoryStat(name: c.name, mode: c.mode, articleCount: count, autoExpirationDays: c.autoExpirationDays);
    }).toList();

    final coverage = alerts.any((a) => a.priority == AlertPriority.blocking)
        ? StockCoverage.critical
        : (alerts.isNotEmpty ? StockCoverage.watch : StockCoverage.ok);

    final accounts = user.isAdmin
        ? (pendingAccounts > 0 ? AccountsStatus.actionNeeded : AccountsStatus.upToDate)
        : AccountsStatus.unknown;

    final scan = user.hasAnyPermission(const ['activate_lot', 'edit_stock'])
        ? ScanMode.available
        : ScanMode.restricted;

    return DashboardData(
      alerts: alerts,
      stockAlertCount: stockAlerts,
      urgentAlertCount: urgentAlerts,
      deliveriesToday: todaysDeliveries.length,
      lotsCreatedToday: lotsCreated,
      scansToday: activations + exits.length,
      activationsToday: activations,
      outboundUnitsToday: outboundToday,
      stockCoverage: coverage,
      accountsStatus: accounts,
      scanMode: scan,
      recentActivity: recentActivity,
      categoryStats: categoryStats,
    );
  }
}
