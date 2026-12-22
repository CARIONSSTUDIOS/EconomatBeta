// Receiving a delivery: codes from the server, the price as a hint, what is
// sent, what was replaced, and the read-only view of a past one.
import 'dart:convert';

import 'package:economat/api/app_nav.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/components/widgets/csv.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/qr_label.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

Map<String, Object?> savedDelivery({List<Map<String, Object?>> replaced = const []}) => {
  'id': 9,
  'reference': 'DLV-261211-AAAA',
  'supplier': 1,
  'supplier_name': 'Ferme du Lac Rose',
  'delivered_at': '2026-12-11',
  'note': '',
  'validated_by': {'id': 1, 'name': 'Awa Diop'},
  'created_at': '2026-12-11T08:00:00+00:00',
  'lots': [
    {...lotJson(20, 'LC-261211-ZZZZ', article: 3, quantity: 12, initial: 12, price: '350.00'), 'article_name': 'Riz'},
  ],
  'changes': {'reference': null, 'lot_codes': replaced, 'created_products': []},
};

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() {
    server = useStockKovo();
    var code = 0;
    server.routes['POST /api/deliveries/codes/'] = (request) {
      final lots = (jsonDecode(request.body) as Map)['lots'] as int;
      return (200, {'reference': 'DLV-261211-AAAA', 'lot_codes': [for (var i = 0; i < lots; i++) 'LC-261211-${++code}AAA']});
    };
    server.routes['GET /api/deliveries/price-hint/'] = (_) => (200, {'unit_price': '350.00'});
    server.routes['POST /api/deliveries/'] = (_) => (201, savedDelivery());
  });

  Finder field(String label) => find.descendant(
      of: find.ancestor(of: find.text(label.toUpperCase()), matching: find.byType(LabeledField)).first,
      matching: find.byType(TextField));

  Future<void> open(WidgetTester tester, {Size size = desktop}) async {
    useSize(tester, size);
    await startApp(tester, server, tab: AppTab.delivery);
  }

  Future<void> chooseSupplier(WidgetTester tester) async {
    await tap(tester, find.widgetWithText(MenuSelect<int>, t.chooseSupplier));
    await tap(tester, find.text('Ferme du Lac Rose').first);
  }

  Future<void> fillLine(WidgetTester tester, String product, String quantity, {String? price}) async {
    final combo = field(t.productFieldLabel);
    await tester.ensureVisible(combo);
    await tester.tap(combo);
    await tester.enterText(combo, product);
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.enterText(field(t.quantityShort), quantity);
    if (price != null) await tester.enterText(field(t.unitPrice), price);
    await tester.pumpAndSettle();
  }

  testWidgets('a product’s line gets the server’s code, its price only on request', (tester) async {
    await open(tester);
    await chooseSupplier(tester);
    await fillLine(tester, 'riz', '12');
    // The existing product, whatever its case: no price filled in by itself.
    expect(find.textContaining(t.newProductTag.toUpperCase()), findsNothing);
    expect(server.requests, contains('GET /api/deliveries/price-hint/?article=3&supplier=1'));
    expect(tester.widget<TextField>(field(t.unitPrice)).controller!.text, isEmpty);
    await tap(tester, find.textContaining('350'));
    expect(tester.widget<TextField>(field(t.unitPrice)).controller!.text, '350');
    expect(find.byType(QrLabel), findsOneWidget);

    await tap(tester, button(t.validateDelivery));
    expect(jsonDecode(server.bodies['POST /api/deliveries/']!.single), {
      'supplier': 1,
      'delivered_at': '2026-12-11',
      'reference': 'DLV-261211-AAAA',
      'lines': [
        // Viandes: the category dates the lot itself, 5 days after.
        {'article': 3, 'quantity': 12, 'unit_price': '350', 'expiry_date': '2026-12-16', 'lot_code': 'LC-261211-1AAA'},
      ],
    });
    final sent = server.headers.firstWhere((h) => h.method == 'POST' && h.url.path == '/api/deliveries/');
    expect(sent.headers['Idempotency-Key'], hasLength(32));
    expect(find.text(t.lotsCreated(1)), findsOneWidget);
    expect(button(t.deliveryValidated), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a new product is sent with its category and threshold, FEFO dated by the rule', (tester) async {
    await open(tester);
    await chooseSupplier(tester);
    await fillLine(tester, 'Agneau', '4');
    expect(find.textContaining(t.newProductTag.toUpperCase()), findsOneWidget);
    await tap(tester, button(t.validateDelivery));
    final line = (jsonDecode(server.bodies['POST /api/deliveries/']!.single) as Map)['lines'][0] as Map;
    // Viandes: 5 days after the delivery, threshold 5.
    expect(line['new_product'], {'name': 'Agneau', 'category': 1, 'threshold': 5});
    expect(line['expiry_date'], '2026-12-16');
    await closeApp(tester);
  });

  testWidgets('replaced codes are said, and a refusal names the line', (tester) async {
    server.routes['POST /api/deliveries/'] = (_) => (201, savedDelivery(replaced: [
      {'line': 1, 'requested': 'LC-261211-1AAA', 'assigned': 'LC-261211-ZZZZ'},
    ]));
    await open(tester);
    await chooseSupplier(tester);
    await fillLine(tester, 'Riz', '12');
    await tap(tester, button(t.validateDelivery));
    expect(find.textContaining(t.lotCodeReplaced('LC-261211-1AAA', 'LC-261211-ZZZZ')), findsOneWidget);

    await tap(tester, button(t.newReceipt));
    server.routes['POST /api/deliveries/'] = (_) => (400, {'detail': '', 'code': 'expiry_required', 'line': 1});
    await chooseSupplier(tester);
    await fillLine(tester, 'Riz', '1');
    await tap(tester, button(t.validateDelivery));
    expect(find.text(t.atLine(t.errorExpiryRequired, '01')), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('nothing is sent before there is a supplier and a complete line', (tester) async {
    await open(tester);
    final validate = find.widgetWithText(ElevatedButton, t.validateDelivery.toUpperCase());
    expect(tester.widget<ElevatedButton>(validate).onPressed, isNull);
    expect(find.text(t.hintSupplier), findsOneWidget);
    await chooseSupplier(tester);
    expect(find.text(t.hintLine), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a supplier is created on the spot', (tester) async {
    final list = [...suppliers];
    server.routes['GET /api/suppliers/'] = (_) => (200, list);
    server.routes['POST /api/suppliers/'] = (_) {
      list.add({...suppliers[0], 'id': 5, 'name': 'Marché Neuf'});
      return (201, list.last);
    };
    await open(tester);
    await tap(tester, find.byIcon(Icons.add).first);
    await tester.enterText(find.widgetWithText(TextField, t.supplierName), 'Marché Neuf');
    await tester.pumpAndSettle();
    await tap(tester, button(t.create));
    expect(find.widgetWithText(MenuSelect<int>, 'Marché Neuf'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a past delivery is read only, with its labels to print and export', (tester) async {
    final printed = <String>[];
    final exported = <List<List<Object?>>>[];
    final print = printPdf, save = saveCsv;
    printPdf = (build, name) async => printed.add(name);
    saveCsv = (name, rows) async {
      exported.add(rows);
      return true;
    };
    addTearDown(() {
      printPdf = print;
      saveCsv = save;
    });
    server.routes['GET /api/deliveries/'] = (_) => (200, page([savedDelivery()]));
    await open(tester, size: phone);
    await tap(tester, button(t.loadDelivery));
    expect(button(t.addLine), findsNothing);
    expect(tester.widget<TextField>(field(t.quantityShort)).enabled, isFalse);
    await tap(tester, button(t.printQr));
    expect(printed, ['DLV-261211-AAAA']);
    await tap(tester, button(t.exportCsv));
    expect(exported.single, hasLength(2));
    expect(exported.single[1], containsAll(['Ferme du Lac Rose', 'Riz', 'LC-261211-ZZZZ', 12]));
    await tap(tester, button(t.scanFirstLot));
    expect(activeTab.value, AppTab.scan);
    await closeApp(tester);
  });

  test('a cell that looks like a formula is not run by the spreadsheet', () {
    expect(csvText([['=1+1', 'a;"b"']]), '"\'=1+1";"a;""b"""');
  });
}
