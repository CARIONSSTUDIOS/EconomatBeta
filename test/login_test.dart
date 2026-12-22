// The last address is offered again, said, and forgettable; the dashboard's
// rows lead to their pages.
import 'package:economat/api/app_nav.dart';
import 'package:economat/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

/// The app started again on the same device, up to the login screen.
Future<void> startApp2(WidgetTester tester) async {
  await tester.pumpWidget(const EconomatApp());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() => server = useStockKovo());

  testWidgets('the last e-mail is offered again, and can be forgotten', (tester) async {
    useSize(tester, phone);
    await startApp(tester, server);
    await closeApp(tester); // signed out
    expect((await SharedPreferences.getInstance()).getString('last_email'), 'awa@lecarre.test');
    // The same device, later: the terms are already accepted.
    await startApp2(tester);
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, 'awa@lecarre.test');
    expect(find.text(t.lastSignIn), findsOneWidget);
    await tap(tester, find.text(t.forgetAction));
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, isEmpty);
    expect(find.text(t.lastSignIn), findsNothing);
    expect((await SharedPreferences.getInstance()).getString('last_email'), isNull);
    await closeApp(tester);
  });

  testWidgets('the dashboard’s rows lead to the product and to the lot', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server);
    await tap(tester, find.byIcon(Icons.center_focus_weak));
    expect(activeTab.value, AppTab.scan);
    activeTab.value = AppTab.dashboard;
    await tester.pumpAndSettle();
    await tap(tester, find.text(t.operationalPriority.toUpperCase()));
    expect(activeTab.value, AppTab.stock);
    await closeApp(tester);
  });
}
