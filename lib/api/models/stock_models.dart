import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/restaurant.dart';

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

/// A lot, as the server sends it (stock.py lot_json).
class Lot {
  const Lot({
    required this.id, required this.code, required this.qr, required this.articleId,
    required this.quantity, required this.initialQuantity, required this.receivedAt,
    required this.status, this.deleted = false, this.expiryDate, this.daysLeft,
    this.supplierId, this.deliveryId, this.purchasePrice, this.articleName = '',
  });

  final int id;
  final String code;

  /// What the label's QR holds.
  final String qr;
  final int articleId;
  final int quantity;
  final int initialQuantity;
  final DateTime? receivedAt;
  final String status; // in_service | nearly_used_up | expired | used_up
  final bool deleted;
  final DateTime? expiryDate;
  final int? daysLeft;
  final int? supplierId;
  final int? deliveryId;

  /// Text ("1250.00"), only with `view_prices`.
  final String? purchasePrice;

  /// Only in delivery and purchase answers.
  final String articleName;

  factory Lot.fromJson(Map<String, dynamic> j) => Lot(
    id: j['id'] as int,
    code: j['code']?.toString() ?? '',
    qr: j['qr']?.toString() ?? '',
    articleId: _int(j['article']),
    quantity: _int(j['quantity']),
    initialQuantity: _int(j['initial_quantity']),
    receivedAt: parseCivilDate(j['received_at']),
    status: j['status']?.toString() ?? 'in_service',
    deleted: j['deleted'] == true,
    expiryDate: parseCivilDate(j['expiry_date']),
    daysLeft: (j['days_left'] as num?)?.toInt(),
    supplierId: (j['supplier'] as num?)?.toInt(),
    deliveryId: (j['delivery'] as num?)?.toInt(),
    purchasePrice: j['purchase_price']?.toString(),
    articleName: j['article_name']?.toString() ?? '',
  );
}

/// `GET /api/articles/<id>/`: the product and its open lots, earliest expiry first.
class ProductSheet {
  const ProductSheet({required this.article, required this.lots});
  final Article article;
  final List<Lot> lots;

  factory ProductSheet.fromJson(Map<String, dynamic> j) => ProductSheet(
    article: Article.fromJson(j),
    lots: [for (final lot in j['lots'] as List? ?? const []) Lot.fromJson(lot as Map<String, dynamic>)],
  );
}

/// A storage location (fridge, shelf), with what its printed QR holds.
class StorageLocation {
  const StorageLocation({required this.id, required this.name, required this.code, required this.qr});
  final int id;
  final String name;
  final String code;
  final String qr;

  factory StorageLocation.fromJson(Map<String, dynamic> j) => StorageLocation(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    code: j['code']?.toString() ?? '',
    qr: j['qr']?.toString() ?? '',
  );
}

/// Why an exit would be refused, and (FEFO) the lot that must go first.
class ExitDecision {
  const ExitDecision({required this.allowed, required this.code, this.earlierLot});
  final bool allowed;

  /// 'ok' | 'lot_expired' | 'lot_used_up' | 'fefo_earlier_lot' | 'quantity_exceeds_lot' | 'lot_deleted'
  final String code;
  final LotBrief? earlierLot;

  factory ExitDecision.fromJson(Map<String, dynamic> j) => ExitDecision(
    allowed: j['allowed'] == true,
    code: j['code']?.toString() ?? '',
    earlierLot: j['earlier_lot'] is Map ? LotBrief.fromJson(Map<String, dynamic>.from(j['earlier_lot'] as Map)) : null,
  );
}

class LotBrief {
  const LotBrief({required this.id, required this.code, required this.quantity, this.expiryDate});
  final int id;
  final String code;
  final int quantity;
  final DateTime? expiryDate;

  factory LotBrief.fromJson(Map<String, dynamic> j) => LotBrief(
    id: _int(j['id']),
    code: j['code']?.toString() ?? '',
    quantity: _int(j['quantity']),
    expiryDate: parseCivilDate(j['expiry_date']),
  );
}

/// One lot of a storage location, in the order it should be used.
class LocationEntry {
  const LocationEntry({
    required this.lotId, required this.code, required this.quantity, required this.productId,
    required this.productName, required this.unit, required this.expired, this.expiryDate, this.daysLeft,
  });
  final int lotId;
  final String code;
  final int quantity;
  final int productId;
  final String productName;
  final String unit;
  final bool expired;
  final DateTime? expiryDate;
  final int? daysLeft;

  factory LocationEntry.fromJson(Map<String, dynamic> j) {
    final lot = j['lot'] as Map<String, dynamic>;
    final product = j['product'] as Map<String, dynamic>;
    return LocationEntry(
      lotId: _int(lot['id']),
      code: lot['code']?.toString() ?? '',
      quantity: _int(lot['quantity']),
      productId: _int(product['id']),
      productName: product['name']?.toString() ?? '',
      unit: product['unit']?.toString() ?? '',
      expired: j['expired'] == true,
      expiryDate: parseCivilDate(lot['expiry_date']),
      daysLeft: (j['days_left'] as num?)?.toInt(),
    );
  }
}

/// What a scanned value points to (POST /api/scan/).
sealed class ScanResult {
  const ScanResult();

  static List<Article> _suggestions(Map<String, dynamic> j) =>
      [for (final a in j['suggestions'] as List? ?? const []) Article.fromJson(a as Map<String, dynamic>)];

  factory ScanResult.fromJson(Map<String, dynamic> j) => switch (j['kind']) {
    'lot' => ScannedLot(
      lot: Lot.fromJson(j['lot'] as Map<String, dynamic>),
      product: Article.fromJson(j['product'] as Map<String, dynamic>),
      decision: ExitDecision.fromJson(j['decision'] as Map<String, dynamic>),
      suggestions: _suggestions(j),
    ),
    'location' => ScannedLocation(
      location: StorageLocation.fromJson(j['location'] as Map<String, dynamic>),
      contents: [for (final e in j['contents'] as List? ?? const []) LocationEntry.fromJson(e as Map<String, dynamic>)],
    ),
    'other_restaurant' => ScannedElsewhere(j['restaurant']?.toString() ?? ''),
    _ => ScannedUnknown(value: j['value']?.toString() ?? '', suggestions: _suggestions(j)),
  };
}

class ScannedLot extends ScanResult {
  const ScannedLot({required this.lot, required this.product, required this.decision, required this.suggestions});
  final Lot lot;
  final Article product;
  final ExitDecision decision;
  final List<Article> suggestions;
}

class ScannedLocation extends ScanResult {
  const ScannedLocation({required this.location, required this.contents});
  final StorageLocation location;
  final List<LocationEntry> contents;
}

/// A label of another restaurant.
class ScannedElsewhere extends ScanResult {
  const ScannedElsewhere(this.restaurant);
  final String restaurant;
}

class ScannedUnknown extends ScanResult {
  const ScannedUnknown({required this.value, required this.suggestions});
  final String value;
  final List<Article> suggestions;
}