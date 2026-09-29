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

class Category {
  const Category({required this.id, required this.name, required this.mode});
  final int id;
  final String name;
  final String mode; // 'standard' | 'fefo' | 'multi_lots

  factory Category.fromJson(Map<String, dynamic> j) => Category(
      id: j['id'] as int,
      name: j['name']?.toString() ?? '',
      mode: j['mode']?.toString() ?? 'standard',
  );
}

DateTime? _parseCivilDate(String? s) {
  if (s == null || s.isEmpty) return null;
  final p = s.split('-');
  if (p.length != 3) return null;
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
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

  factory Batch.fromJson(Map<String, dynamic> j) => Batch(
    id: j['id'] as int,
    articleId: j['article'] as int,
    quantity: j['quantity'] as int? ?? 0,
    code: j['code']?.toString(),
    expiryDate: _parseCivilDate(j['expiry_date']?.toString()),
    receivedAt: _parseCivilDate(j['received_at']?.toString()) ?? DateTime.now(),
  );
}

class AlertItem {
  const AlertItem ({
    required this.id, required this.articleId, required this.type,
    required this.read, required this.createdAt
  });

  final int id;
  final int? articleId;
  final String type; // 'threshold' | 'expiration'
  final bool read;
  final DateTime createdAt;

  factory AlertItem.fromJson(Map<String, dynamic> j) => AlertItem(
    id: j['id'] as int,
    articleId: j['article'] as int?,
    type: j['type']?.toString() ?? '',
    read: j['read'] == true,
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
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
  const DeliveryItem ({required this.id, required this.status, required this.createdAt});

  final int id;
  final String status;
  final DateTime createdAt;

  factory DeliveryItem.fromJson(Map<String, dynamic> j) => DeliveryItem(
    id: j['id'] as int,
    status: j['status']?.toString() ?? '',
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  );
}

bool _isToday(DateTime d) {
  final now = DateTime.now();
  return d.year == now.year && d.month == now.month && d.day == now.day;
}

class WatchItem {
  const WatchItem ({
    required this.articleName, required this.unit, required this.batchCode,
    required this.remaining, required this.threshold, required this.daysLeft,
    required this.shelfLifeDays,
  });

  final String articleName;
  final String unit;
  final String batchCode;
  final int remaining;
  final int threshold;
  final int daysLeft;
  final int shelfLifeDays;

  bool get blocking => daysLeft < 0;

  /// Fraction of the shelf life already elapsed (0→1): serves
  /// as a visual urgency indicator on the progress bar. Assumption
  /// (the mockup does not specify the calculation): the fuller the bar, the
  /// closer one is to—or past—the expiration date.
  double get elapsedFraction {
    if (threshold <= 0) return 1;
    return ((shelfLifeDays - daysLeft) / shelfLifeDays).clamp(0, 1).toDouble();
  }
}

class ActivityItem {
  const ActivityItem ({required this.type, required this.detail, required this.time});

  final String type;
  final String detail;
  final DateTime time;
}

class CategoryStat {
  const CategoryStat ({required this.name, required this.mode, required this.articleCount});

  final String name;
  final String mode;
  final int articleCount;
}

enum StockCoverage { ok, watch, critical }
enum ScanMode { available, restricted }
enum AccountsStatus { upToDate, actionNeeded, unknown }

class DashboardData {
  const DashboardData ({
    required this.thresholdAlertCount, required this.urgentThresholdCount,
    required this.deliveriesToday, required this.batchesToday,
    required this.scansToday, required this.outboundUnitsToday,
    required this.stockCoverage, required this.accountsStatus, required this.scanMode,
    required this.watchQueue, required this.recentActivity, required this.categoryStats,
  });

  final int thresholdAlertCount;
  final int urgentThresholdCount;
  final int deliveriesToday;
  final int batchesToday;
  final int scansToday;
  final int outboundUnitsToday;
  final StockCoverage stockCoverage;
  final AccountsStatus accountsStatus;
  final ScanMode scanMode;
  final List<WatchItem> watchQueue;
  final List<ActivityItem> recentActivity;
  final List<CategoryStat> categoryStats;

  WatchItem? get topPriority => watchQueue.isEmpty ? null : watchQueue.first;

  factory DashboardData.build ({
    required dynamic user, // CurrentUser (typed dynamic to avoid cross import)
    required List<Article> articles,
    required List<Category> categories,
    required List<Batch> batches,
    required List<AlertItem> alerts,
    required List<MovementItem> movements,
    required List<DeliveryItem> deliveries,
    required int pendingAccounts,
  }) {
    final articleById = { for (final a in articles) a.id: a };

    final unreadThreshold = alerts.where((a) => a.type == 'threshold' && !a.read).toList();
    final urgentThreshold = unreadThreshold.where((a) {
      final article = articleById[a.articleId];
      return article != null && article.stockQuantity == 0;
    }).length;

    final deliveriesToday = deliveries.where((d) => _isToday(d.createdAt)).length;
    final batchesToday = batches.where((b) => _isToday(b.receivedAt)).length;

    final movementsToday = movements.where((m) => _isToday(m.createdAt)).toList();
    final scansToday = movementsToday.where((m) => m.type == 'activation').length;
    final outboundToday = movementsToday.where((m) => m.type == 'kitchen_exit' || m.type == 'loss').fold<int>(0, (sum, m) => sum + m.quantity);

    // Monitoring queue: same rule as apps/alerts/utils.py
    // check_expiration_dates (window = 50% of the retention period).
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final watchQueue = <WatchItem>[];
    for (final batch in batches) {
      if (batch.expiryDate == null || batch.quantity <= 0) continue;
      final article = articleById[batch.articleId];
      final shelfLife = article?.shelfLifeDays ?? 7;
      final warningDays = (shelfLife ~/ 2) < 1 ? 1 : shelfLife ~/ 2;
      final daysLeft = batch.expiryDate!.difference(todayDate).inDays;
      if (daysLeft > warningDays) continue;
      watchQueue.add(WatchItem(
        articleName: article?.name ?? '-',
        unit: article?.unit ?? '',
        batchCode: batch.code ?? 'LOT-${batch.id}',
        remaining: batch.quantity,
        threshold: article?.minThreshold ?? 0,
        daysLeft: daysLeft,
        shelfLifeDays: shelfLife
      ));
    }
    watchQueue.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));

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
      return CategoryStat(name: c.name, mode: c.mode, articleCount: count);
    }).toList();

    final coverage = articles.any((a) => a.stockQuantity == 0)
      ? StockCoverage.critical
      : (unreadThreshold.isNotEmpty ? StockCoverage.watch : StockCoverage.ok);

    final accounts = (user.isAdmin as bool)
      ? (pendingAccounts > 0 ? AccountsStatus.actionNeeded : AccountsStatus.upToDate)
      : AccountsStatus.unknown;

    final scan = (user.hasAnyPermission(['activate_lot', 'edit_stock']) as bool)
      ? ScanMode.available
      : ScanMode.restricted;

    return DashboardData(
        thresholdAlertCount: unreadThreshold.length,
        urgentThresholdCount: urgentThreshold,
        deliveriesToday: deliveriesToday,
        batchesToday: batchesToday,
        scansToday: scansToday,
        outboundUnitsToday: outboundToday,
        stockCoverage: coverage,
        accountsStatus: accounts,
        scanMode: scan,
        watchQueue: watchQueue,
        recentActivity: recentActivity,
        categoryStats: categoryStats
    );
  }
}


///---------------------------------------------------
/// Alerts
///---------------------------------------------------

enum ActionSeverity { blocking, urgent, attention }

class ActionItem {
  const ActionItem({
    required this.severity, required this.articleName, required this.unit, required this.kind, this.batchCode, this.remaining, this.threshold, this.daysLeft, this.expiryDate
  });
  final ActionSeverity severity;
  final String articleName;
  final String unit;
  final String kind;
  final String? batchCode;
  final int? remaining;
  final int? threshold;
  final int? daysLeft;
  final DateTime? expiryDate;
}

/// "Action queue" summary: combines expiration (batches) and thresholds (items).
/// Assumption (the mockup does not specify the exact rule):
/// - BLOCKING = batch already expired (blocks dispatch)
/// - URGENT   = item completely out of stock (stock = 0)
/// - ATTENTION = expiring soon (not yet expired) OR low but non-zero stock

List<ActionItem> buildActionItems({required List<Article> articles, required List<Batch> batches}) {
  final articleById = { for (final a in articles) a.id: a };
  final items = <ActionItem>[];

  final today = DateTime.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  for (final batch in batches) {
    if (batch.expiryDate == null || batch.quantity <= 0) continue;
    final article = articleById[batch.articleId];
    final shelfLife = article?.shelfLifeDays ?? 7;
    final warningDays = (shelfLife ~/ 2) < 1 ? 1 : shelfLife ~/2;
    final daysLeft = batch.expiryDate!.difference(todayDate).inDays;
    if (daysLeft > warningDays) continue;
    items.add(ActionItem(
      severity: daysLeft < 0 ? ActionSeverity.blocking : ActionSeverity.attention,
      articleName: article?.name ?? '-',
      unit: article?.unit ?? '',
      kind: daysLeft < 0 ? 'expired' : 'expiring',
      batchCode: batch.code ?? 'LOT-${batch.id}',
      remaining: batch.quantity,
      expiryDate: batch.expiryDate,
    ));
  }

  for (final article in articles) {
    if (article.stockQuantity > article.minThreshold) continue;
    items.add(ActionItem(
      severity: article.stockQuantity == 0 ? ActionSeverity.urgent : ActionSeverity.attention,
      articleName: article.name,
      unit: article.unit,
      kind: article.stockQuantity == 0 ? 'outOfStock' : 'lowStock',
      remaining: article.stockQuantity,
      threshold: article.minThreshold,
    ));
  }

  const rank = {ActionSeverity.blocking: 0, ActionSeverity.urgent: 1, ActionSeverity.attention: 2};
  items.sort((a, b) {
    final byRank = rank[a.severity]!.compareTo(rank[b.severity]!);
    return byRank != 0 ? byRank : (a.daysLeft ?? 999).compareTo(b.daysLeft ?? 999);
  });
  return items;
}