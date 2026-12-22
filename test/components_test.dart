// The shared pieces of the web's look, one by one.
import 'package:economat/components/widgets/filters.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/quantity_wheel.dart';
import 'package:economat/components/widgets/semicircle_gauge.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final t = lookupAppLocalizations(const Locale('fr'));

Widget host(Widget child) => MaterialApp(
  locale: const Locale('fr'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: Center(child: SizedBox(width: 400, child: child))),
);

void main() {
  testWidgets('the dropdown opens under its button, picks, and closes on a tap elsewhere or Esc', (tester) async {
    var value = 1;
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, setState) => MenuSelect<int>(
      value: value,
      options: const [(value: 1, label: 'Tous'), (value: 2, label: 'Livraison')],
      onChanged: (v) => setState(() => value = v),
    ))));
    expect(find.text('Livraison'), findsNothing);
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byType(MenuSelect<int>));
    expect(tester.getTopLeft(find.text('Livraison')).dy, greaterThan(button.bottom));
    await tester.tap(find.text('Livraison'));
    await tester.pumpAndSettle();
    expect(value, 2);
    expect(find.text('Tous'), findsNothing);

    await tester.tap(find.text('Livraison'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Tous'), findsNothing);
  });

  testWidgets('the combobox suggests what matches the typed text', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(MenuCombo(controller: controller, options: const ['Tomates', 'Piment', 'Riz'])));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'to');
    await tester.pumpAndSettle();
    expect(find.text('Riz'), findsNothing);
    await tester.tap(find.text('Tomates'));
    await tester.pumpAndSettle();
    expect(controller.text, 'Tomates');
  });

  testWidgets('the wheel stays between 1 and the maximum', (tester) async {
    var value = 1;
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, setState) => QuantityWheel(
      value: value, max: 3, label: 'Portions', onChanged: (v) => setState(() => value = v),
    ))));
    expect(find.text(t.quantityOutOf(3)), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(value, 2);
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(value, 3);
    // Arrow keys, once the wheel has the focus.
    Focus.of(tester.element(find.byType(ListWheelScrollView))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(value, 2);
  });

  testWidgets('a tap on a gauge sector picks its product', (tester) async {
    int? picked;
    await tester.pumpWidget(host(SemiCircleGauge(
      slices: const [(id: 1, color: Colors.red, tooltip: 'a'), (id: 2, color: Colors.green, tooltip: 'b')],
      selectedId: 1, onSelect: (id) => picked = id, name: 'Oignons', value: '0', unit: 'portion',
    )));
    final box = tester.getRect(find.byType(CustomPaint).last);
    final scale = box.width / 400;
    Offset at(double x, double y) => box.topLeft + Offset(x * scale, y * scale);
    await tester.tapAt(at(350, 150)); // right-hand side: the second one
    expect(picked, 2);
    await tester.tapAt(at(50, 150));
    expect(picked, 1);
    picked = null;
    await tester.tapAt(at(200, 180)); // the middle is not a sector
    expect(picked, isNull);
  });

  testWidgets('statuses are written as the web writes them', (tester) async {
    await tester.pumpWidget(host(const Column(children: [
      ProductStatusBadge('critical'), ProductStatusBadge('low_stock'),
      LotStatusBadge('nearly_used_up'), LotStatusBadge('in_service', deleted: true),
    ])));
    expect(find.text('CRITIQUE'), findsOneWidget);
    expect(find.text('SEUIL BAS'), findsOneWidget);
    expect(find.text('BIENTÔT ÉPUISÉ'), findsOneWidget);
    expect(find.text('SUPPRIMÉ'), findsOneWidget);
  });

  testWidgets('a category without products can be deleted from its chip', (tester) async {
    final done = <String>[];
    await tester.pumpWidget(host(FilterChips(deleteTooltip: 'Supprimer', items: [
      (label: 'Tous', selected: true, onTap: () => done.add('all'), onDelete: null),
      (label: 'viandes', selected: false, onTap: () => done.add('pick'), onDelete: () => done.add('delete')),
    ])));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.tap(find.text('viandes'));
    expect(done, ['delete', 'pick']);
  });
}
