// The label sheet: the restaurant's format, and the PDF made from it.
import 'dart:convert';

import 'package:economat/components/labels/label_format.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final t = lookupAppLocalizations(const Locale('fr'));

LabelData label(int i) => LabelData(
  restaurant: 'Le Carré · Plateau', productName: 'Crème fraîche épaisse de la ferme', lotCode: 'LC-261211-A1B$i',
  quantity: '12', qrValue: 'kovo://lecarre/lot/LC-261211-A1B$i', categoryLabel: 'Produits laitiers · FEFO',
  expiry: DateTime(2026, 12, 18), receivedAt: DateTime(2026, 12, 11),
);

/// The pages a PDF declares.
int pages(List<int> bytes) => RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(bytes)).length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('fr'));

  test('the server’s format is read within kovo’s limits', () {
    final format = LabelFormat.fromJson({'preset_id': 'custom', 'columns': 9, 'rows': 0, 'margin_mm': 2, 'gutter_mm': '4.5'});
    expect(format.columns, 4);
    expect(format.rows, 1);
    expect(format.marginMm, 8);
    expect(format.gutterMm, 4.5);
    expect(LabelFormat.fromJson(null), LabelFormat.presets.first);
    expect(LabelFormat.fromJson(format.toJson()), format);
  });

  test('four labels per A4 page are the web’s size', () {
    const format = LabelFormat();
    expect(format.labelWidthMm, closeTo(91.7, 0.1));
    expect(format.labelHeightMm, closeTo(135.2, 0.1));
    expect(format.scale, closeTo(1.0, 0.01));
  });

  test('the sheet fills its pages in the chosen format', () async {
    final labels = [for (var i = 0; i < 9; i++) label(i)];
    expect(pages(await labelsPdf(labels, const LabelFormat(), t)), 3);
    expect(pages(await labelsPdf(labels, LabelFormat.presets[2], t)), 2); // 8 per page
    expect(pages(await labelsPdf([label(0)], const LabelFormat(columns: 4, rows: 8, marginMm: 30, gutterMm: 15), t)), 1);
  });

  test('copies are numbered', () {
    final copy = label(1).numbered(1, 3);
    expect(copy.copy, 1);
    expect(copy.copies, 3);
    expect(copy.lotCode, label(1).lotCode);
  });
}
