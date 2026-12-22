import 'package:economat/api/restaurant.dart';

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
double _money(Object? v) => double.tryParse(v?.toString() ?? '') ?? 0;

/// One lot bought (GET /api/purchases/).
class Purchase {
  const Purchase({
    required this.lotId, required this.code, required this.articleId, required this.articleName,
    required this.categoryId, required this.supplierId, required this.supplierName,
    required this.quantity, required this.unitPrice, required this.amount, required this.receivedAt,
  });
  final int lotId;
  final String code;
  final int articleId;
  final String articleName;
  final int categoryId;
  final int? supplierId;
  final String supplierName;

  /// What arrived (not what is left).
  final int quantity;
  final double unitPrice;
  final double amount;
  final DateTime receivedAt;

  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(
    lotId: j['id'] as int,
    code: j['code']?.toString() ?? '',
    articleId: _int(j['article']),
    articleName: j['article_name']?.toString() ?? '',
    categoryId: _int(j['category']),
    supplierId: (j['supplier'] as num?)?.toInt(),
    supplierName: j['supplier_name']?.toString() ?? '',
    quantity: _int(j['initial_quantity']),
    unitPrice: _money(j['purchase_price']),
    amount: _money(j['amount']),
    receivedAt: parseCivilDate(j['received_at'])!,
  );
}

/// The prices paid for some lots, oldest first.
class PriceStats {
  PriceStats(Iterable<Purchase> purchases)
      : lots = [...purchases]..sort((a, b) {
          final byDay = a.receivedAt.compareTo(b.receivedAt);
          return byDay != 0 ? byDay : a.lotId.compareTo(b.lotId);
        });

  final List<Purchase> lots;

  int get quantity => lots.fold(0, (sum, p) => sum + p.quantity);
  double get amount => lots.fold(0, (sum, p) => sum + p.amount);

  Iterable<double> get _prices => lots.map((p) => p.unitPrice).where((p) => p > 0);
  double get first => _prices.firstOrNull ?? 0;
  double get last => _prices.lastOrNull ?? 0;
  double get min => _prices.fold(first, (a, b) => b < a ? b : a);
  double get max => _prices.fold(first, (a, b) => b > a ? b : a);
  bool get changed => min != max;

  /// From the first price paid to the last one, in percent.
  double get delta => first > 0 ? (last - first) / first * 100 : 0;
}

/// One product's line of the inventory: everything bought of it, and the same
/// by supplier, the one that weighs most first.
class PurchaseRow {
  PurchaseRow(List<Purchase> purchases)
      : articleId = purchases.first.articleId,
        name = purchases.first.articleName,
        categoryId = purchases.first.categoryId,
        total = PriceStats(purchases),
        suppliers = _bySupplier(purchases);

  final int articleId;
  final String name;
  final int categoryId;
  final PriceStats total;
  final List<({int? id, String name, PriceStats stats})> suppliers;

  /// Worth opening: something to compare.
  bool get expandable => suppliers.length > 1 || suppliers.any((s) => s.stats.lots.length > 1);

  static List<({int? id, String name, PriceStats stats})> _bySupplier(List<Purchase> purchases) {
    final groups = <int?, List<Purchase>>{};
    for (final p in purchases) {
      (groups[p.supplierId] ??= []).add(p);
    }
    return [
      for (final e in groups.entries) (id: e.key, name: e.value.first.supplierName, stats: PriceStats(e.value)),
    ]..sort((a, b) => b.stats.amount.compareTo(a.stats.amount));
  }

  static List<PurchaseRow> group(List<Purchase> purchases) {
    final groups = <int, List<Purchase>>{};
    for (final p in purchases) {
      (groups[p.articleId] ??= []).add(p);
    }
    return [for (final g in groups.values) PurchaseRow(g)]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }
}

/// GET /api/purchases/: every lot bought in the period, and the server's total.
class PurchaseReport {
  const PurchaseReport({required this.purchases, required this.total});
  final List<Purchase> purchases;
  final double total;
}

/// GET /api/purchases/prices/?article=: each supplier's prices for one product.
class SupplierPrice {
  const SupplierPrice({
    required this.name, required this.active, required this.latest, required this.lowest,
    required this.highest, required this.lots, this.latestAt,
  });
  final String name;
  final bool active;
  final double latest;
  final double lowest;
  final double highest;
  final int lots;
  final DateTime? latestAt;

  factory SupplierPrice.fromJson(Map<String, dynamic> j) => SupplierPrice(
    name: j['name']?.toString() ?? '',
    active: j['active'] == true,
    latest: _money(j['latest']),
    lowest: _money(j['lowest']),
    highest: _money(j['highest']),
    lots: _int(j['lots']),
    latestAt: parseCivilDate(j['latest_at']),
  );
}