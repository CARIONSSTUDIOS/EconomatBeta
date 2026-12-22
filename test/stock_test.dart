// The stock page: filters, the product sheet, corrections and their rights.
import 'dart:convert';

import 'package:economat/api/app_nav.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/pages/stock/correction_block.dart';
import 'package:economat/pages/stock/product_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() => server = useStockKovo());

  testWidgets('the most urgent products come first, and the filters combine', (tester) async {
    useSize(tester, phone);
    await startApp(tester, server, tab: AppTab.stock);
    expect(find.text(t.visibleProducts(3)), findsNothing); // eyebrow is uppercased
    expect(find.text(t.visibleProducts(3).toUpperCase()), findsOneWidget);
    double y(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(y('Poulet fermier désossé'), lessThan(y('Crème fraîche')));
    expect(y('Crème fraîche'), lessThan(y('Riz')));

    await tap(tester, find.text(t.statusCritical.toUpperCase()).first);
    expect(find.text('Riz'), findsNothing);
    await tester.enterText(find.byType(TextField), 'crème');
    await tester.pumpAndSettle();
    expect(find.text(t.noVisibleProduct), findsOneWidget);
    await tap(tester, button(t.resetFilters));
    expect(find.text('Riz'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a product opens its sheet as a page on a phone', (tester) async {
    useSize(tester, phone);
    await startApp(tester, server, tab: AppTab.stock);
    await tap(tester, find.text('Poulet fermier désossé'));
    expect(find.byType(ProductSheetPage), findsOneWidget);
    expect(find.text('VIANDES · ${t.modeFefoStrict}'.toUpperCase()), findsOneWidget);
    // Service counts what can still be served: the expired lot's 3 aren't.
    expect(find.text(t.statService.toUpperCase()), findsOneWidget);
    expect(find.text('4'), findsWidgets);
    expect(find.text('LC-261101-7F3K'), findsOneWidget);
    // The lot's scan button leads to Scan with that lot.
    await tap(tester, find.byIcon(Icons.center_focus_weak));
    expect(find.byType(ProductSheetPage), findsNothing);
    expect(activeTab.value, AppTab.scan);
    await closeApp(tester);
  });

  testWidgets('correcting a quantity sends only that, with a repeat key', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server, tab: AppTab.stock);
    await tap(tester, button(t.editAction));
    final block = find.byType(CorrectionBlock);
    expect(block, findsOneWidget);
    final quantity = find.descendant(of: block, matching: find.widgetWithText(TextField, '3'));
    await tester.enterText(quantity, '2');
    await tap(tester, button(t.saveCorrection));
    final sent = server.requests.indexWhere((r) => r.startsWith('POST /api/batches/7/correct/'));
    expect(sent, isNot(-1));
    expect(jsonDecode(server.bodies['POST /api/batches/7/correct/']!.single), {'quantity': 2});
    final request = server.headers.firstWhere((h) => h.url.path == '/api/batches/7/correct/');
    expect(request.headers['Idempotency-Key'], matches(RegExp(r'^[a-z0-9]{32}$')));
    expect(find.text(t.correctionSaved), findsOneWidget);
    // Nothing else changed: the product itself wasn't written.
    expect(server.requests.where((r) => r.startsWith('PATCH')), isEmpty);
    await closeApp(tester);
  });

  testWidgets('a correction shows only the fields the account may change', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server,
        user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook'), tab: AppTab.stock);
    await tap(tester, button(t.editAction));
    Finder label(String text) => find.descendant(of: find.byType(CorrectionBlock), matching: find.text(text.toUpperCase()));
    expect(label(t.remainingQuantityLabel), findsOneWidget);
    expect(label(t.productThreshold), findsOneWidget);
    expect(label(t.expiryLabel), findsNothing);
    expect(label(t.deleteLotAction), findsNothing);
    expect(label(t.deleteProductAction), findsOneWidget);
    // No history right: no traceability.
    expect(find.text(t.traceTitle.toUpperCase()), findsNothing);
    expect(server.requests.where((r) => r.contains('/api/movements/')), isEmpty);
    await closeApp(tester);
  });

  testWidgets('without any editing right there is no edit button', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server,
        user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook', effective: ['view_history']), tab: AppTab.stock);
    expect(button(t.editAction), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a refusal is shown in the app’s own words', (tester) async {
    useSize(tester, desktop);
    server.routes['DELETE /api/articles/1/'] = (_) => (400, {'detail': '', 'code': 'product_has_history'});
    await startApp(tester, server, tab: AppTab.stock);
    await tap(tester, button(t.editAction));
    await tap(tester, button(t.deleteProductAction));
    await tap(tester, find.widgetWithText(OutlinedButton, t.genericDelete.toUpperCase()));
    expect(find.text(t.errorProductHasHistory), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('only an empty category can be deleted', (tester) async {
    useSize(tester, desktop);
    server.routes['DELETE /api/categories/2/'] = (_) => (204, null);
    await startApp(tester, server, tab: AppTab.stock);
    // Épicerie has no product; Viandes has three.
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    await tap(tester, find.byIcon(Icons.delete_outline));
    await tap(tester, find.widgetWithText(OutlinedButton, t.genericDelete.toUpperCase()));
    expect(server.requests, contains('DELETE /api/categories/2/'));
    await closeApp(tester);
  });

  testWidgets('the location list offers what the server has', (tester) async {
    useSize(tester, desktop);
    server.routes['PATCH /api/articles/1/'] = (_) => (200, articles[0]);
    await startApp(tester, server, tab: AppTab.stock);
    await tap(tester, button(t.editAction));
    await tap(tester, find.widgetWithText(MenuSelect<int>, t.noLocation));
    await tap(tester, find.text('Frigo 1'));
    await tap(tester, button(t.saveCorrection));
    expect(jsonDecode(server.bodies['PATCH /api/articles/1/']!.single), {'storage_location': 4});
    await closeApp(tester);
  });
}
