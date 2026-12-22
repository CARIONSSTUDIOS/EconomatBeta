import 'package:economat/api/models/dashboard_models.dart';

/// One row of the history page: a movement, or a delivery's entries together.
class HistoryEntry {
  const HistoryEntry(this.movements);

  /// Newest first; several only for one delivery's entries.
  final List<MovementItem> movements;

  MovementItem get first => movements.first;
  bool get isDelivery => movements.length > 1 || (first.type == 'entry' && first.note.isNotEmpty);

  /// Entries share their delivery's reference as their note: they make one
  /// row, as on the web. Everything else stays one row each.
  static List<HistoryEntry> group(List<MovementItem> movements) {
    final entries = <HistoryEntry>[];
    final deliveries = <String, List<MovementItem>>{};
    for (final movement in movements) {
      if (movement.type != 'entry' || movement.note.isEmpty) {
        entries.add(HistoryEntry([movement]));
        continue;
      }
      final group = deliveries[movement.note];
      if (group == null) {
        final started = deliveries[movement.note] = [movement];
        entries.add(HistoryEntry(started)); // grows as its other lines come
      } else {
        group.add(movement);
      }
    }
    return entries;
  }
}