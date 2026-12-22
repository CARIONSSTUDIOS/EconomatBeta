// The side panels: alerts that lead to their page, the new settings sections,
// and the photo frame.
import 'dart:convert';
import 'dart:typed_data';

import 'package:economat/api/app_nav.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/photo_cropper.dart';
import 'package:economat/components/widgets/side_panel.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'app_driver.dart';
import 'fake_kovo.dart';
import 'stock_fixtures.dart';

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() {
    server = useStockKovo();
    server.routes['GET /api/devices/'] = (_) => (200, [
      {
        'id': 'd1', 'name': 'Tablette cuisine', 'platform': 'android', 'app_version': '0.9.0',
        'enrolled_at': '2026-12-01T09:00:00+00:00', 'last_seen_at': '2026-12-11T09:00:00+00:00', 'revoked_at': null,
        'revoked_by': '', 'signed_in': [{'id': 1, 'name': 'Awa Diop'}],
      },
    ]);
    server.routes['POST /api/devices/d1/revoke/'] = (_) => (200, {});
    server.routes['POST /api/system/support-access/'] =
        (_) => (200, {'open': true, 'until': '2026-12-13T09:00:00+00:00', 'reason': 'panne'});
    server.routes['GET /api/system/audit/'] = (_) => (200, page([
      {
        'id': 1, 'at': '2026-12-10T09:00:00+00:00', 'actor': {'id': 1, 'name': 'Awa Diop'}, 'action': 'device.revoked',
        'target': {'type': 'device', 'id': 'd9', 'label': 'Vieux téléphone'}, 'details': {},
      },
    ]));
    server.routes['POST /api/locations/'] = (_) => (201, location);
    server.routes['PATCH /api/system/settings/'] = (_) => (200, fullSettings);
    server.routes['PATCH /api/articles/1/'] = (_) => (200, articles[0]);
  });

  Future<void> openSettings(WidgetTester tester, {Size size = desktop, Map<String, Object?>? user}) async {
    useSize(tester, size);
    await startApp(tester, server, user: user);
    await tap(tester, find.byIcon(Icons.settings_outlined));
  }

  /// The panel builds what is near the screen only.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final panel = find.descendant(of: find.byType(SingleChildScrollView).last, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(finder, 200, scrollable: panel);
    await tester.pumpAndSettle();
  }

  testWidgets('an alert opens the page it is about', (tester) async {
    useSize(tester, desktop);
    await startApp(tester, server);
    await tap(tester, find.byIcon(Icons.notifications_none));
    expect(find.text(t.countSuggestions.toUpperCase()), findsOneWidget);
    server.routes['POST /api/alerts/1/read/'] = (_) => (200, {});
    await tap(tester, find.descendant(of: find.byType(SidePanel), matching: find.byIcon(Icons.center_focus_weak)).first);
    expect(activeTab.value, AppTab.scan);
    expect(server.requests, contains('POST /api/alerts/1/read/'));
    expect(jsonDecode(server.bodies['POST /api/scan/']!.last), {'value': 'LC-261101-7F3K'});
    await closeApp(tester);
  });

  testWidgets('a location is created with the ZN- prefix and a product put away', (tester) async {
    await openSettings(tester);
    await reveal(tester, find.widgetWithText(TextField, t.locationNameHint));
    await tester.enterText(find.widgetWithText(TextField, t.locationNameHint), 'Frigo 2');
    await tester.enterText(find.widgetWithText(TextField, 'ZN-FRIGO2'), 'frigo2');
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ElevatedButton, t.create.toUpperCase()).last);
    // The last create button on screen belongs to the location form.
    expect(server.bodies['POST /api/locations/'], isNotNull);
    expect(jsonDecode(server.bodies['POST /api/locations/']!.single), {'name': 'Frigo 2', 'code': 'ZN-FRIGO2'});

    await reveal(tester, find.text(t.placeProducts.toUpperCase()));
    await tap(tester, find.widgetWithText(MenuSelect<int>, t.notPlaced));
    await tap(tester, find.text('Frigo 1').last);
    expect(jsonDecode(server.bodies['PATCH /api/articles/1/']!.single), {'storage_location': 4});
    await closeApp(tester);
  });

  testWidgets('a location’s sign is printed', (tester) async {
    final printed = <String>[];
    final print = printPdf;
    printPdf = (build, name) async => printed.add(name);
    addTearDown(() => printPdf = print);
    await openSettings(tester, size: phone);
    await reveal(tester, find.byTooltip(t.printLocationQr));
    await tap(tester, find.byTooltip(t.printLocationQr));
    expect(printed, ['ZN-FRIGO1']);
    await closeApp(tester);
  });

  testWidgets('a label preset is saved with the restaurant’s settings', (tester) async {
    await openSettings(tester);
    await reveal(tester, find.text(t.preset8));
    await tap(tester, find.text(t.preset8));
    expect(jsonDecode(server.bodies['PATCH /api/system/settings/']!.single), {
      'label_format': {'preset_id': 'a4-8', 'columns': 2, 'rows': 4, 'margin_mm': 12.0, 'gutter_mm': 2.6},
    });
    expect(find.text(t.formatSaved), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('devices, support access and the audit log', (tester) async {
    await openSettings(tester);
    await reveal(tester, find.text('Tablette cuisine'));
    expect(find.text(t.signedInNames('Awa Diop')), findsOneWidget);
    await tap(tester, button(t.revokeAction));
    await tap(tester, find.widgetWithText(OutlinedButton, t.revokeAction.toUpperCase()).last);
    expect(server.requests, contains('POST /api/devices/d1/revoke/'));

    await reveal(tester, button(t.supportOpen));
    await tap(tester, button(t.supportOpen));
    expect(button(t.supportClose), findsOneWidget);

    await reveal(tester, button(t.auditShow));
    await tap(tester, button(t.auditShow));
    await reveal(tester, find.text('${t.auditDeviceRevoked} · Vieux téléphone'));
    await closeApp(tester);
  });

  testWidgets('a manager sees locations, not the admin sections', (tester) async {
    await openSettings(tester, user: userJson(id: 2, name: 'Moussa Fall', role: 'econome'));
    expect(find.text(t.locationsSection.toUpperCase()), findsOneWidget);
    expect(find.text(t.devicesSection.toUpperCase()), findsNothing);
    expect(find.text(t.labelFormatSection.toUpperCase()), findsNothing);
    expect(server.requests.where((r) => r.contains('/api/devices/') || r.contains('/api/system/audit/')), isEmpty);
    await closeApp(tester);
  });

  testWidgets('the photo is dragged and zoomed in its frame', (tester) async {
    final picture = Uint8List.fromList(img.encodePng(img.Image(width: 400, height: 200)));
    Framing framing = (zoom: 1, panX: 0, panY: 0);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: Center(child: StatefulBuilder(
        builder: (context, setState) => PhotoFrame(bytes: picture, framing: framing, onChanged: (v) => setState(() => framing = v)),
      ))),
    ));
    for (var i = 0; i < 20 && find.byType(Image).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(find.byType(Image), findsOneWidget);
    // Dragged right: the frame looks further left, down to the edge.
    await tester.drag(find.byType(PhotoFrame), const Offset(60, 40));
    await tester.pump();
    expect(framing.panX, lessThan(0));
    expect(framing.panY, 0); // nothing above or below at this zoom
    await tester.drag(find.byType(PhotoFrame), const Offset(900, 0));
    await tester.pump();
    expect(framing.panX, -1);
    // The wheel zooms, up to four times.
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(tester.getCenter(find.byType(PhotoFrame)));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -10000)));
    await tester.pump();
    expect(framing.zoom, PhotoFrame.maxZoom);
  });
}
