// The history: the filters the server gets, pages loaded as the list is
// scrolled, a delivery's lines in one row, and who the user list holds.
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/history_entries.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

Map<String, Object?> line(int id, String type, {
  String name = 'Riz', int article = 3, int quantity = 2, String note = '', String user = 'Fatou Sarr', int userId = 4,
  Map<String, Object?> details = const {}, int before = 10, int after = 8,
}) => {
  'id': id, 'type': type, 'article': article, 'lot': 7, 'quantity': quantity,
  'lot_quantity_before': before, 'lot_quantity_after': after, 'note': note, 'details': details,
  'user': {'id': userId, 'name': user}, 'created_at': '2026-12-10T10:15:00+00:00',
  'article_name': name, 'lot_code': 'LC-261101-7F3K',
};

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() {
    server = useStockKovo();
    server.routes['GET /api/movements/'] = (request) {
      final number = int.parse(request.url.queryParameters['page'] ?? '1');
      return (200, {
        'results': [
          if (number == 1) ...[
            line(1, 'entry', note: 'BL-1', quantity: 12),
            line(2, 'entry', note: 'BL-1', name: 'Crème fraîche', article: 2, quantity: 4),
            line(3, 'loss', note: 'tombé'),
            line(4, 'correction', details: {'from_web': 'deleted_lot'}, quantity: 1),
            for (var i = 10; i < 40; i++) line(i, 'kitchen_exit'),
          ] else
            line(99, 'deletion', note: 'vieux lot'),
        ],
        'count': 35, 'page': number, 'page_size': 50, 'has_next': number == 1,
      });
    };
  });

  Future<void> open(WidgetTester tester, {Size size = desktop, Map<String, Object?>? user}) async {
    useSize(tester, size);
    await startApp(tester, server, user: user, tab: AppTab.history);
  }

  testWidgets('a delivery’s lines make one row that opens', (tester) async {
    await open(tester);
    expect(find.text(t.operationsShown(35).toUpperCase()), findsOneWidget);
    expect(find.text('Riz, Crème fraîche'), findsOneWidget);
    expect(find.textContaining('BL-1'), findsOneWidget);
    await tap(tester, find.text('Riz, Crème fraîche'));
    expect(find.text('12 portions'), findsOneWidget);
    // A line of a lot the web had deleted.
    expect(find.textContaining(t.lotUnknown), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('filters and search are asked of the server', (tester) async {
    await open(tester);
    await tap(tester, find.text(t.allTypes));
    // The web's short menu: scroll it to the type.
    await tester.scrollUntilVisible(find.text(t.typeLoss), 60,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tap(tester, find.text(t.typeLoss).last);
    expect(server.requests.last, 'GET /api/movements/?type=loss&page=1&page_size=50'); // only the rows
    await tester.enterText(find.widgetWithText(TextField, t.searchHistory), 'riz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(server.requests.last, 'GET /api/movements/?type=loss&q=riz&page=1&page_size=50');
    await closeApp(tester);
  });

  testWidgets('the next page loads near the end of the list', (tester) async {
    await open(tester, size: phone);
    const second = 'GET /api/movements/?page=2&page_size=50';
    expect(server.requests, isNot(contains(second)));
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
      await tester.pumpAndSettle();
    }
    expect(server.requests.where((r) => r == second), hasLength(1));
    expect(find.textContaining('vieux lot'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a non-admin chooses among the people in the rows', (tester) async {
    await open(tester, user: userJson(id: 4, name: 'Ibrahima Sy', role: 'cook', effective: ['view_history']));
    expect(server.requests, isNot(contains('GET /api/accounts/')));
    expect(server.requests.where((r) => r.contains('/api/deliveries/')), isEmpty);
    await tap(tester, find.text(t.allUsers));
    expect(find.text('Fatou Sarr'), findsWidgets);
    await closeApp(tester);
  });

  test('grouping keeps the order and only joins the same delivery', () {
    final entries = HistoryEntry.group([
      for (final j in [
        line(1, 'entry', note: 'A'), line(2, 'kitchen_exit'), line(3, 'entry', note: 'B'), line(4, 'entry', note: 'A'),
      ])
        MovementItem.fromJson(j),
    ]);
    expect([for (final e in entries) e.movements.length], [2, 1, 1]);
    expect(entries[0].isDelivery, isTrue);
    expect(entries[1].isDelivery, isFalse);
  });
}
