// Every new page with something on it, on every kind of screen the app keeps
// working on, in both languages and both themes. A layout that overflows fails.
import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:economat/api/app_nav.dart';
import 'package:economat/api/locale_notifier.dart';
import 'package:economat/api/theme_mode_controller.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

const _long = 'Filet de poulet fermier désossé sans peau, élevé en plein air';

typedef Screen = ({String name, Size size, double scale, bool hinge});

const screens = <Screen>[
  (name: 'phone', size: Size(375, 812), scale: 1, hinge: false),
  (name: 'small phone, large text', size: Size(360, 740), scale: 1.5, hinge: false),
  (name: 'phone sideways', size: Size(812, 375), scale: 1, hinge: false),
  (name: 'phone sideways, large text', size: Size(740, 360), scale: 1.5, hinge: false),
  (name: 'tablet upright', size: Size(820, 1180), scale: 1, hinge: false),
  (name: 'tablet', size: Size(1180, 820), scale: 1, hinge: false),
  (name: 'tablet, large text', size: Size(1180, 820), scale: 1.5, hinge: false),
  (name: 'desktop', size: Size(1440, 900), scale: 1, hinge: false),
  (name: 'smallest window', size: Size(400, 600), scale: 1, hinge: false),
  (name: 'dual screen', size: Size(1114, 720), scale: 1, hinge: true),
];

FakeKovo _server() {
  final server = useStockKovo();
  final longArticle = articleJson(1, _long, quantity: 1234567, threshold: 1000000, status: 'expiring_soon');
  server.routes['GET /api/articles/'] = (_) => (200, {'today': '2026-12-11', 'results': [longArticle, articles[1], articles[2]]});
  server.routes['GET /api/articles/1/'] = (_) => (200, {
    ...longArticle,
    'open_lots': 2,
    'lots': [lotJson(7, 'LC-261101-7F3K-ABCDEFGH', quantity: 123456, initial: 999999, status: 'nearly_used_up'), lotJson(8, 'LC-261201-A1B2')],
  });
  server.routes['POST /api/scan/'] = (request) {
    final value = (jsonDecode(request.body) as Map)['value'] as String;
    if (value == 'ZONE') {
      return (200, {'kind': 'location', 'location': {...location, 'name': 'Chambre froide positive du fond du couloir'}, 'contents': [
        {'lot': {'id': 7, 'code': 'LC-261101-7F3K', 'quantity': 123456, 'expiry_date': '2026-12-13'},
          'product': {'id': 1, 'name': _long, 'unit': 'portions'}, 'expired': false, 'days_left': 2},
      ]});
    }
    if (value.isEmpty) return (200, {'kind': 'unknown', 'value': '', 'suggestions': [longArticle]});
    return (200, {
      'kind': 'lot', 'lot': lotJson(7, 'LC-261101-7F3K', quantity: 4), 'product': longArticle,
      'decision': {'allowed': false, 'code': 'fefo_earlier_lot', 'earlier_lot': {'id': 9, 'code': 'LC-EARLY', 'quantity': 2, 'expiry_date': '2026-12-12'}},
      'suggestions': [longArticle],
    });
  };
  server.routes['POST /api/deliveries/codes/'] = (_) => (200, {'reference': 'DLV-261211-AAAA', 'lot_codes': ['LC-261211-AAAA']});
  server.routes['GET /api/deliveries/'] = (_) => (200, page([
    {...delivery, 'supplier_name': 'Coopérative maraîchère des Niayes et de la Petite Côte', 'lots': [{...lotJson(7, 'LC-261101-7F3K'), 'article_name': _long}]},
  ]));
  server.routes['GET /api/purchases/'] = (_) => (200, {
    ...page([
      for (var i = 0; i < 2; i++)
        {
          ...lotJson(20 + i, 'LC-261101-7F3K-$i', article: 1, initial: 100000, price: '${1250000 + i}.00'),
          'supplier': 1 + i, 'supplier_name': 'Coopérative maraîchère des Niayes', 'article_name': _long,
          'category': 1, 'received_at': '2026-12-0${1 + i}', 'amount': '125000000000.00',
        },
    ]),
    'total': '250000000000.00', 'from': '2026-11-12', 'to': '2026-12-11', 'by_supplier': [], 'by_category': [],
  });
  server.routes['GET /api/purchases/prices/'] = (_) => (200, {'article': 1, 'history': [], 'suppliers': [
    {'supplier': 1, 'name': 'Coopérative maraîchère des Niayes', 'active': false, 'latest': '1250000.00', 'latest_at': '2026-12-01',
      'lowest': '1250000.00', 'highest': '1250000.00', 'lots': 30},
  ]});
  server.routes['GET /api/movements/'] = (_) => (200, page([
    {...movement, 'id': 1, 'type': 'entry', 'note': 'DLV-261211-AAAA-LONG-REFERENCE', 'article_name': _long},
    {...movement, 'id': 2, 'type': 'correction', 'note': 'Recompté après la livraison du matin, deux sacs abîmés', 'article_name': _long,
      'details': {'expiry_before': '2026-12-20', 'expiry_after': '2026-12-22'},
      'user': {'id': 9, 'name': 'Marie-Antoinette Ndiaye-Sarr'}},
  ]));
  server.routes['GET /api/devices/'] = (_) => (200, [
    {'id': 'd1', 'name': 'Tablette de la réserve sèche, près de la porte', 'platform': 'android', 'app_version': '0.9.0',
      'enrolled_at': '2026-12-01T09:00:00+00:00', 'last_seen_at': '2026-12-11T09:00:00+00:00', 'revoked_at': null,
      'revoked_by': '', 'signed_in': [{'id': 1, 'name': 'Marie-Antoinette Ndiaye-Sarr'}]},
  ]);
  server.routes['GET /api/system/audit/'] = (_) => (200, page([]));
  return server;
}

void main() {
  setUpAll(loadFont);

  for (final screen in screens) {
    for (final english in [false, true]) {
      // Both languages and themes on the screens where room is shortest.
      if (english && screen.scale == 1 && screen.size.width > 812) continue;
      testWidgets('new pages on a ${screen.name}${english ? ', English and dark' : ''}', (tester) async {
        final server = _server();
        useSize(tester, screen.size, textScale: screen.scale);
        if (screen.hinge) {
          tester.view.displayFeatures = const [
            DisplayFeature(bounds: Rect.fromLTRB(540, 0, 574, 720), type: DisplayFeatureType.hinge, state: DisplayFeatureState.postureFlat),
          ];
        }
        await startApp(tester, server);
        final broken = <String>[];
        void check(String step) {
          final error = tester.takeException();
          if (error != null) broken.add('$step: ${error.toString().split('\n').first}');
        }
        check('dashboard');
        final words = lookupAppLocalizations(Locale(english ? 'en' : 'fr'));
        if (english) {
          localeNotifier.value = const Locale('en');
          ThemeModeController.instance.mode.value = ThemeMode.dark;
          addTearDown(() {
            localeNotifier.value = const Locale('fr');
            ThemeModeController.instance.mode.value = ThemeMode.system;
          });
          await tester.pumpAndSettle();
        }

        Future<void> show(AppTab tab) async {
          activeTab.value = tab;
          await tester.pumpAndSettle();
        }

        /// Draws the whole page: scrolls down to its end.
        Future<void> scrollThrough() async {
          for (var i = 0; i < 25; i++) {
            final list = find.byType(Scrollable).evaluate().where((e) {
              final state = (e as StatefulElement).state as ScrollableState;
              return state.position.axis == Axis.vertical && state.position.extentAfter > 0 && state.position.maxScrollExtent > 0;
            }).toList();
            if (list.isEmpty) break;
            for (final element in list) {
              final position = ((element as StatefulElement).state as ScrollableState).position;
              position.jumpTo((position.pixels + 500).clamp(0, position.maxScrollExtent));
            }
            await tester.pumpAndSettle();
          }
          for (final element in find.byType(Scrollable).evaluate()) {
            final position = ((element as StatefulElement).state as ScrollableState).position;
            if (position.axis == Axis.vertical) position.jumpTo(0);
          }
          await tester.pumpAndSettle();
        }

        // Stock: the list or the two columns, a sheet and its correction.
        await show(AppTab.stock);
        await scrollThrough();
        final product = find.text(_long);
        if (button(words.editAction).evaluate().isEmpty) await tap(tester, product);
        await tap(tester, button(words.editAction));
        await scrollThrough();
        if (find.byTooltip(words.closeLabel).evaluate().isNotEmpty) await tap(tester, find.byTooltip(words.closeLabel).last);

        check('stock');

        // Scan: a lot with a long name, then a location.
        openTab(AppTab.scan, lotCode: 'LC-261101-7F3K');
        await tester.pumpAndSettle();
        await scrollThrough();
        check('scan lot');
        openTab(AppTab.scan, lotCode: 'ZONE');
        await tester.pumpAndSettle();
        await scrollThrough();

        check('scan location');

        // Delivery: a filled new line, then a past one.
        await show(AppTab.delivery);
        final field = find.widgetWithText(TextField, words.chooseOrType);
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.enterText(field, 'Un produit tout neuf au nom particulièrement long');
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        final quantity = find.descendant(
            of: find.ancestor(of: find.text(words.quantityShort.toUpperCase()), matching: find.byType(LabeledField)).first,
            matching: find.byType(TextField));
        await tester.ensureVisible(quantity);
        await tester.enterText(quantity, '100000');
        await tester.pumpAndSettle();
        await scrollThrough();
        check('delivery');
        await tap(tester, button(words.loadDelivery));
        await scrollThrough();

        check('past delivery');

        // Inventory with huge amounts, a row opened and compared.
        await show(AppTab.inventory);
        await tap(tester, find.text(_long));
        await tap(tester, button(words.allPrices));
        await scrollThrough();

        check('inventory');

        // History with a delivery row opened.
        await show(AppTab.history);
        await scrollThrough();
        final received = find.textContaining('DLV-261211-AAAA-LONG');
        await tester.scrollUntilVisible(received, 150,
            scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first);
        await tap(tester, received);
        await scrollThrough();

        check('history');

        // Panels.
        await tap(tester, find.byIcon(Icons.notifications_none));
        await scrollThrough();
        check('alerts');
        await tap(tester, find.byIcon(Icons.close));
        await tap(tester, find.byIcon(Icons.settings_outlined));
        await scrollThrough();
        check('settings');
        await tap(tester, find.byTooltip(words.closeLabel).first);

        await closeApp(tester);
        expect(broken, isEmpty);
      });
    }
  }
}
