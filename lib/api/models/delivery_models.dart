import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';

/// A delivery as the server keeps it (deliveries/views.py delivery_json).
class DeliveryRecord {
  const DeliveryRecord({
    required this.id, required this.reference, required this.supplierId, required this.supplierName,
    required this.deliveredAt, required this.lots, this.note = '',
  });

  final int id;
  final String reference;
  final int? supplierId;
  final String supplierName;
  final DateTime? deliveredAt;
  final String note;
  final List<Lot> lots;

  factory DeliveryRecord.fromJson(Map<String, dynamic> j) => DeliveryRecord(
    id: j['id'] as int,
    reference: j['reference']?.toString() ?? '',
    supplierId: (j['supplier'] as num?)?.toInt(),
    supplierName: j['supplier_name']?.toString() ?? '',
    deliveredAt: parseCivilDate(j['delivered_at']),
    note: j['note']?.toString() ?? '',
    lots: [for (final lot in j['lots'] as List? ?? const []) Lot.fromJson(lot as Map<String, dynamic>)],
  );
}

/// A code of the form that another device had taken meanwhile.
typedef ReplacedCode = ({String requested, String assigned});

/// What saving a delivery answers: the delivery, and what was replaced.
class SavedDelivery {
  const SavedDelivery({required this.delivery, this.reference, this.lotCodes = const []});
  final DeliveryRecord delivery;
  final ReplacedCode? reference;
  final List<ReplacedCode> lotCodes;

  static ReplacedCode _code(Map j) => (requested: j['requested']?.toString() ?? '', assigned: j['assigned']?.toString() ?? '');

  factory SavedDelivery.fromJson(Map<String, dynamic> j) {
    final changes = j['changes'] as Map? ?? const {};
    final reference = changes['reference'];
    return SavedDelivery(
      delivery: DeliveryRecord.fromJson(j),
      reference: reference is Map ? _code(reference) : null,
      lotCodes: [for (final c in changes['lot_codes'] as List? ?? const []) _code(c as Map)],
    );
  }
}