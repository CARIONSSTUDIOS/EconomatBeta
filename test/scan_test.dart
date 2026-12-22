// The scan page: a USB scanner's keys, the server's decision, exit and loss.
import 'dart:convert';

import 'package:economat/api/app_nav.dart';
import 'package:economat/components/widgets/qr_label.dart';
import 'package:economat/components/widgets/quantity_wheel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

/// Types like a USB scanner, ending with Enter.
Future<void> scan(WidgetTester tester, String value) async {
  for (final c in value.split('')) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA, character: c);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
  }
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

Map<String, Object?> lotAnswer({
  String code = 'ok', int quantity = 4, String status = 'in_service', Map<String, Object?>? earlier,
}) => {
  'kind': 'lot',
  'lot': lotJson(7, 'LC-261101-7F3K', quantity: quantity, status: status),
  'product': articles[0],
  'decision': {'allowed': code == 'ok', 'code': code, 'earlier_lot': ?earlier},
  'suggestions': [articles[1]],
};

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  late Map<String, Object?> answer;
  setUp(() {
    server = useStockKovo();
    answer = lotAnswer();
    server.routes['POST /api/scan/'] = (request) {
      final value = (jsonDecode(request.body) as Map)['value'] as String;
      if (value.isEmpty) return (200, {'kind': 'unknown', 'value': '', 'suggestions': [articles[2]]});
      return (200, answer);
    };
    server.routes['POST /api/movements/'] = (_) => (201, {'movement': movement, 'lot': lotJson(7, 'LC-261101-7F3K')});
  });

  Future<void> open(WidgetTester tester, {Map<String, Object?>? user, Size size = desktop}) async {
    useSize(tester, size);
    await startApp(tester, server, user: user, tab: AppTab.scan);
  }

  testWidgets('a scanner’s keys read a lot, and an exit is sent once with a key', (tester) async {
    await open(tester);
    expect(find.text('Riz'), findsOneWidget); // the server's suggestions
    await scan(tester, 'LC-261101-7F3K');
    expect(jsonDecode(server.bodies['POST /api/scan/']!.last), {'value': 'LC-261101-7F3K'});
    expect(find.text(t.rulesOk), findsOneWidget);
    expect(find.byType(QrLabel), findsOneWidget);
    expect(find.text('Crème fraîche'), findsOneWidget);

    tester.widget<QuantityWheel>(find.byType(QuantityWheel)).onChanged(3);
    await tester.pumpAndSettle();
    await tap(tester, button(t.recordExit));
    expect(jsonDecode(server.bodies['POST /api/movements/']!.single), {'type': 'kitchen_exit', 'lot': 7, 'quantity': 3});
    final sent = server.headers.firstWhere((h) => h.url.path == '/api/movements/' && h.method == 'POST');
    expect(sent.headers['Idempotency-Key'], hasLength(32));
    expect(find.text(t.exitRecorded), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a lost answer is retried with the same key, a new exit gets a new one', (tester) async {
    var fail = true;
    server.routes['POST /api/movements/'] = (_) => fail ? (500, {'detail': '', 'code': 'server_error'}) : (201, {});
    await open(tester);
    await scan(tester, 'LC-261101-7F3K');
    await tap(tester, button(t.recordExit));
    fail = false;
    await tap(tester, button(t.recordExit));
    await tap(tester, button(t.recordExit));
    final keys = [
      for (final h in server.headers.where((h) => h.method == 'POST' && h.url.path == '/api/movements/'))
        h.headers['Idempotency-Key'],
    ];
    expect(keys, hasLength(3));
    expect(keys[0], keys[1]);
    expect(keys[2], isNot(keys[1]));
    await closeApp(tester);
  });

  testWidgets('an expired lot can only leave as a loss', (tester) async {
    answer = lotAnswer(code: 'lot_expired', status: 'expired');
    await open(tester);
    await scan(tester, 'LC-261101-7F3K');
    expect(find.text(t.errorLotExpired), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, t.actionBlocked.toUpperCase())).onPressed, isNull);
    await tap(tester, button(t.recordLoss));
    await tester.enterText(find.byType(TextField).last, 'tombé');
    await tap(tester, find.widgetWithText(OutlinedButton, t.recordLoss.toUpperCase()).last);
    expect(jsonDecode(server.bodies['POST /api/movements/']!.single), {'type': 'loss', 'lot': 7, 'quantity': 1, 'note': 'tombé'});
    await closeApp(tester);
  });

  testWidgets('FEFO: the earlier lot is named and can be read', (tester) async {
    answer = lotAnswer(code: 'fefo_earlier_lot', earlier: {'id': 9, 'code': 'LC-EARLY', 'quantity': 2, 'expiry_date': '2026-12-12'});
    await open(tester);
    await scan(tester, 'LC-261101-7F3K');
    expect(find.text(t.errorFefoEarlierLot), findsOneWidget);
    expect(find.textContaining('LC-EARLY'), findsOneWidget);
    await tap(tester, button(t.readThisLot));
    expect(jsonDecode(server.bodies['POST /api/scan/']!.last), {'value': 'LC-EARLY'});
    await closeApp(tester);
  });

  testWidgets('without edit_stock a lot is read, not taken out', (tester) async {
    await open(tester, user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook', effective: ['view_history']));
    await scan(tester, 'LC-261101-7F3K');
    expect(button(t.recordExit), findsNothing);
    expect(button(t.recordLoss), findsNothing);
    expect(find.byType(QuantityWheel), findsNothing);
    expect(button(t.productRecord), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a location lists its lots; unknown and other restaurants are said', (tester) async {
    await open(tester, size: phone);
    answer = {
      'kind': 'location',
      'location': location,
      'contents': [
        {
          'lot': {'id': 7, 'code': 'LC-261101-7F3K', 'quantity': 3, 'expiry_date': '2026-12-10'},
          'product': {'id': 1, 'name': 'Poulet fermier désossé', 'unit': 'portions'},
          'expired': true, 'days_left': -1,
        },
      ],
    };
    await scan(tester, 'kovo://lecarre/zone/ZN-FRIGO1');
    expect(find.text('Frigo 1'), findsOneWidget);
    expect(find.text(t.expiredLotsHere(1)), findsOneWidget);
    await tap(tester, find.byIcon(Icons.close));

    answer = {'kind': 'other_restaurant', 'restaurant': 'chezautre'};
    await scan(tester, 'kovo://chezautre/lot/X');
    expect(find.text(t.otherRestaurantLabel('chezautre')), findsOneWidget);

    answer = {'kind': 'unknown', 'value': 'NOPE', 'suggestions': []};
    await scan(tester, 'nope');
    expect(find.text(t.qrNotInBase), findsWidgets);
    await closeApp(tester);
  });

  testWidgets('keys typed in a field, or with the scanner off, are not a scan', (tester) async {
    await open(tester);
    final before = server.bodies['POST /api/scan/']!.length;
    await tap(tester, find.text(t.scanReady.toUpperCase()));
    await scan(tester, 'ABC');
    expect(find.text(t.scannerOff), findsWidgets);
    expect(server.bodies['POST /api/scan/'], hasLength(before));
    await closeApp(tester);
  });

  testWidgets('a lot asked for by another page is read', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server);
    openTab(AppTab.scan, lotCode: 'LC-261101-7F3K');
    await tester.pumpAndSettle();
    expect(find.text(t.rulesOk), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('where there is no camera, camera mode says so', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await open(tester);
    await tap(tester, button(t.cameraMode));
    expect(find.text(t.cameraUnsupported), findsWidgets);
    await closeApp(tester);
    debugDefaultTargetPlatformOverride = null;
  });
}
