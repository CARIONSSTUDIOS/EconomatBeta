// The inventory: the period asked, the rows by product, a row opened, the
// price comparison, and who may see it.
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/purchase_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

Map<String, Object?> purchase(int id, int article, String name, int quantity, String price, String day, {
  int supplier = 1, String supplierName = 'Ferme du Lac Rose',
}) => {
  ...lotJson(id, 'LC-$id', article: article, initial: quantity, quantity: 0, price: '$price.00'),
  'supplier': supplier,
  'supplier_name': supplierName,
  'received_at': day,
  'article_name': name,
  'category': 1,
  'delivery_reference': 'BL-$id',
  'amount': '${quantity * int.parse(price)}.00',
};

Map<String, Object?> report(List<Map<String, Object?>> rows) => {
  ...page(rows),
  'from': '2026-11-12',
  'to': '2026-12-11',
  'total': '${rows.fold(0, (sum, r) => sum + double.parse(r['amount']! as String).round())}.00',
  'by_supplier': [],
  'by_category': [],
};

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() {
    server = useStockKovo();
    server.routes['GET /api/purchases/'] = (_) => (200, report([
      purchase(1, 3, 'Riz', 10, '300', '2026-11-20'),
      purchase(2, 3, 'Riz', 10, '350', '2026-12-01', supplier: 2, supplierName: 'Marché'),
      purchase(3, 2, 'Crème fraîche', 5, '1000', '2026-12-02'),
    ]));
    server.routes['GET /api/purchases/prices/'] = (_) => (200, {
      'article': 3,
      'suppliers': [
        {'supplier': 1, 'name': 'Ferme du Lac Rose', 'active': false, 'latest': '300.00', 'latest_at': '2026-11-20', 'lowest': '280.00', 'highest': '300.00', 'lots': 2},
      ],
      'history': [],
    });
    server.routes['GET /api/articles/3/'] = (_) => (200, {...articles[2], 'lots': []});
  });

  Future<void> open(WidgetTester tester, {Size size = desktop}) async {
    useSize(tester, size);
    await startApp(tester, server, tab: AppTab.inventory);
  }

  testWidgets('the last 30 restaurant days, one line per product, amounts in the currency', (tester) async {
    await open(tester);
    expect(server.requests, contains('GET /api/purchases/?from=2026-11-12&to=2026-12-11&page_size=200&page=1'));
    expect(find.text(t.productsInPeriod(2).toUpperCase()), findsOneWidget);
    const fcfa = Currency();
    expect(find.text(fcfa.format(11500, 'fr')), findsOneWidget); // the server's total
    expect(find.text(fcfa.formatRange(300, 350, 'fr')), findsOneWidget);
    expect(find.text('+16,7 %'), findsOneWidget);
    expect(find.text(t.otherSuppliers(1)), findsOneWidget);

    await tap(tester, find.text('Riz'));
    expect(find.text('2026-11-20'), findsOneWidget);
    await tap(tester, button(t.allPrices));
    expect(find.text('Ferme du Lac Rose (${t.inactiveSupplier})'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('cards on a phone, and a filter asks the server again', (tester) async {
    await open(tester, size: phone);
    await tap(tester, find.text(t.allSuppliers));
    await tap(tester, find.text('Ferme du Lac Rose').last);
    expect(server.requests.where((r) => r.startsWith('GET /api/purchases/?') && r.contains('supplier=1')), isNotEmpty);
    await closeApp(tester);
  });

  testWidgets('an alert’s “Comparer” opens the product’s prices', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server);
    openTab(AppTab.inventory, articleId: 3);
    await tester.pumpAndSettle();
    expect(find.text(t.priceCompare.toUpperCase()), findsOneWidget);
    expect(server.requests, contains('GET /api/purchases/prices/?article=3'));
    await closeApp(tester);
  });

  testWidgets('without view_prices there is no inventory', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server, user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook'));
    expect(button(t.navInventory), findsNothing);
    await closeApp(tester);
  });

  test('rows group by product, the heaviest supplier first', () {
    final rows = PurchaseRow.group([
      for (final j in [
        purchase(1, 3, 'Riz', 1, '300', '2026-12-05'),
        purchase(2, 3, 'Riz', 10, '300', '2026-12-01', supplier: 2, supplierName: 'B'),
      ])
        Purchase.fromJson(j),
    ]);
    expect(rows.single.suppliers.first.name, 'B');
    expect(rows.single.total.changed, isFalse);
    expect(rows.single.expandable, isTrue);
  });
}
