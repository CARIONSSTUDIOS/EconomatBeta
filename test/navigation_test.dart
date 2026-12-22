// The six tabs: each only with the right its routes need.
import 'package:economat/api/app_nav.dart';
import 'package:economat/pages/dashboard_page.dart';
import 'package:economat/pages/stock_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() => server = useFakeKovo());

  List<String> labels() => [
    for (final label in [t.navDashboard, t.navDelivery, t.navStock, t.navInventory, t.navHistory, t.navScan])
      if (find.text(label.toUpperCase()).evaluate().isNotEmpty) label,
  ];

  testWidgets('an admin has the six tabs, in the web order', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server);
    expect(labels(), [t.navDashboard, t.navDelivery, t.navStock, t.navInventory, t.navHistory, t.navScan]);
    final xs = [for (final label in labels()) tester.getCenter(find.text(label.toUpperCase())).dx];
    expect(xs, orderedEquals([...xs]..sort()));
    // Pages are built at their first visit only.
    expect(find.byType(StockPage, skipOffstage: false), findsNothing);
    await tap(tester, button(t.navStock));
    expect(find.byType(StockPage), findsOneWidget);
    expect(find.byType(DashboardPage, skipOffstage: false), findsOneWidget);
    expect(activeTab.value, AppTab.stock);
    await closeApp(tester);
  });

  testWidgets('a cook has no delivery, inventory or history', (tester) async {
    useSize(tester, phone);
    await startApp(tester, server, user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook'));
    expect(labels(), [t.navDashboard, t.navStock, t.navScan]);
    await closeApp(tester);
  });

  testWidgets('each right brings its own tab', (tester) async {
    useSize(tester, phone);
    await startApp(tester, server,
        user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook', effective: ['view_history']));
    expect(labels(), [t.navDashboard, t.navStock, t.navHistory, t.navScan]);
    await closeApp(tester);
  });

  testWidgets('six tabs fit a phone held sideways and large text', (tester) async {
    for (final (size, scale) in [(const Size(812, 375), 1.0), (const Size(360, 740), 1.5)]) {
      server = useFakeKovo();
      useSize(tester, size, textScale: scale);
      await startApp(tester, server);
      expect(labels(), hasLength(6));
      for (final label in labels()) {
        final rect = tester.getRect(find.text(label.toUpperCase()));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
      }
      await closeApp(tester);
    }
  });
}
