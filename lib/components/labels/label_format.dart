import 'dart:math' as math;

/// The label sheet, on A4 (web lib/label-format.ts; kovo's `label_format`
/// setting): columns and rows per page, the page margin and the gap between
/// labels, in mm.
class LabelFormat {
  const LabelFormat({
    this.presetId = 'a4-4', this.columns = 2, this.rows = 2, this.marginMm = 12, this.gutterMm = 2.6,
  });

  final String presetId;
  final int columns;
  final int rows;
  final double marginMm;
  final double gutterMm;

  static const pageWidthMm = 210.0, pageHeightMm = 297.0;

  /// The label the design is drawn for.
  static const referenceWidthMm = 91.7, referenceHeightMm = 130.6;

  /// Under 8 mm most printers cut the edge off.
  static const minMargin = 8.0, maxMargin = 30.0, minGutter = 0.0, maxGutter = 15.0;

  static const presets = [
    LabelFormat(presetId: 'a4-4', columns: 2, rows: 2),
    LabelFormat(presetId: 'a4-6', columns: 2, rows: 3),
    LabelFormat(presetId: 'a4-8', columns: 2, rows: 4),
    LabelFormat(presetId: 'a4-2', columns: 1, rows: 2),
  ];

  /// kovo accepts up to 4 columns and 8 rows.
  factory LabelFormat.fromJson(Object? json) {
    if (json is! Map) return const LabelFormat();
    num read(String key, num fallback) => num.tryParse(json[key]?.toString() ?? '') ?? fallback;
    return LabelFormat(
      presetId: json['preset_id']?.toString() ?? 'custom',
      columns: read('columns', 2).round().clamp(1, 4),
      rows: read('rows', 2).round().clamp(1, 8),
      marginMm: read('margin_mm', 12).toDouble().clamp(minMargin, maxMargin),
      gutterMm: read('gutter_mm', 2.6).toDouble().clamp(minGutter, maxGutter),
    );
  }

  Map<String, dynamic> toJson() => {
    'preset_id': presetId, 'columns': columns, 'rows': rows, 'margin_mm': marginMm, 'gutter_mm': gutterMm,
  };

  int get perPage => columns * rows;
  double get labelWidthMm => (pageWidthMm - marginMm * 2 - gutterMm * (columns - 1)) / columns;
  double get labelHeightMm => (pageHeightMm - marginMm * 2 - gutterMm * (rows - 1)) / rows;

  /// How much the design shrinks or grows to fit one label.
  double get scale => math.min(labelWidthMm / referenceWidthMm, labelHeightMm / referenceHeightMm);

  /// The printed QR's side (176 of the design's 346 px).
  double get qrMm => referenceWidthMm * 0.51 * scale;

  LabelFormat copyWith({String? presetId, int? columns, int? rows, double? marginMm, double? gutterMm}) => LabelFormat(
    presetId: presetId ?? this.presetId,
    columns: columns ?? this.columns,
    rows: rows ?? this.rows,
    marginMm: marginMm ?? this.marginMm,
    gutterMm: gutterMm ?? this.gutterMm,
  );

  @override
  bool operator ==(Object other) =>
      other is LabelFormat && other.presetId == presetId && other.columns == columns && other.rows == rows &&
      other.marginMm == marginMm && other.gutterMm == gutterMm;

  @override
  int get hashCode => Object.hash(presetId, columns, rows, marginMm, gutterMm);
}

/// What one lot label says.
class LabelData {
  const LabelData({
    required this.restaurant, required this.productName, required this.lotCode, required this.quantity,
    required this.qrValue, this.categoryLabel, this.expiry, this.receivedAt, this.copy, this.copies = 1,
  });

  final String restaurant;
  final String productName;
  final String lotCode;
  final String quantity;
  final String qrValue;

  /// "Viandes · FEFO".
  final String? categoryLabel;
  final DateTime? expiry;
  final DateTime? receivedAt;

  /// 0-based, shown as "1/3" when there are several.
  final int? copy;
  final int copies;

  LabelData numbered(int index, int total) => LabelData(
    restaurant: restaurant, productName: productName, lotCode: lotCode, quantity: quantity, qrValue: qrValue,
    categoryLabel: categoryLabel, expiry: expiry, receivedAt: receivedAt, copy: index, copies: total,
  );
}