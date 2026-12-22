// The real app, screen by screen, against a fake kovo server. A layout that
// overflows on any of these sizes fails the test.
import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/main.dart';
import 'package:economat/pages/accounts_panel.dart';
import 'package:economat/pages/profile_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_kovo.dart';

final t = lookupAppLocalizations(const Locale('fr'));

/// The test font draws every letter as a square, much wider than real text:
/// layouts are checked with Roboto, which ships with Flutter.
Future<void> loadFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final loader = FontLoader('Inter');
  for (final weight in ['Light', 'Regular', 'Medium']) {
    final file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf');
    if (file.existsSync()) loader.addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
  }
  await loader.load();
}

typedef Screen = ({String name, Size size, double textScale, List<DisplayFeature> features});

const screens = <Screen>[
  (name: 'phone', size: Size(375, 812), textScale: 1, features: []),
  (name: 'small phone, large text', size: Size(360, 740), textScale: 1.5, features: []),
  (name: 'phone sideways', size: Size(812, 375), textScale: 1, features: []),
  (name: 'tablet', size: Size(1280, 800), textScale: 1, features: []),
  (
    name: 'dual screen',
    size: Size(1114, 720),
    textScale: 1,
    features: [
      DisplayFeature(
        bounds: Rect.fromLTRB(540, 0, 574, 720),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ],
  ),
];

void useScreen(WidgetTester tester, Screen screen) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screen.size;
  tester.view.displayFeatures = screen.features;
  tester.platformDispatcher.textScaleFactorTestValue = screen.textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.text(label.toUpperCase());

/// Lists only build what is near the screen: scroll the open panel to it.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: find.byType(Scrollable).last);
  await tester.pumpAndSettle();
}

/// Signs out and removes the app, so no timer is left running.
Future<void> closeApp(WidgetTester tester) async {
  sessionController.value = null;
  await tester.pumpAndSettle();
  await tester.pumpWidget(const SizedBox());
}

/// From a new device to the dashboard.
Future<void> startAndSignIn(WidgetTester tester) async {
  await tester.pumpWidget(const EconomatApp());
  await tester.pumpAndSettle();
  await tap(tester, button(t.acceptLabel));
  await tester.enterText(find.byType(TextField).at(0), 'awa@lecarre.test');
  await tester.enterText(find.byType(TextField).at(1), 'a-good-password');
  await tap(tester, find.widgetWithText(ElevatedButton, t.login));
}

void main() {
  setUpAll(loadFont);
  late FakeKovo server;
  setUp(() => server = useFakeKovo());

  for (final screen in screens) {
    testWidgets('every screen, on a ${screen.name}', (tester) async {
      useScreen(tester, screen);
      await startAndSignIn(tester);

      // Dashboard.
      expect(find.text('LE CARRÉ'), findsWidgets);
      expect(find.text('Poulet fermier désossé'), findsWidgets);
      expect(find.text(t.kpiTodayExits.toUpperCase()), findsOneWidget);
      expect(find.text('Viandes'), findsOneWidget);

      // Alerts: four unread, then none.
      await tap(tester, find.byIcon(Icons.notifications_none));
      await reveal(tester, find.text(t.unreadCount(4)));
      await tap(tester, button(t.markAllRead));
      expect(find.text(t.unreadCount(4)), findsNothing);
      await tap(tester, find.byIcon(Icons.close));

      // Accounts, with the rights editor and the new account form.
      await tap(tester, find.byIcon(Icons.group_outlined));
      await tap(tester, button(t.newAccount));
      expect(find.text(t.newAccountNote), findsOneWidget);
      await tap(tester, button(t.cancel));
      await reveal(tester, button(t.rights).first);
      await tap(tester, button(t.rights));
      await reveal(tester, find.text(t.adminFullAccessNote));
      await tap(tester, find.byIcon(Icons.close));

      // Settings: every section is built.
      await tap(tester, find.byIcon(Icons.settings_outlined));
      for (final text in [t.supplierBook, t.localBackup, t.identitySection, t.dangerZone, t.activeCategory]) {
        expect(find.text(text.toUpperCase()), findsWidgets, reason: text);
      }
      await tap(tester, button(t.exportDataLabel));
      expect(find.text(t.exportDataMessage), findsOneWidget);
      await tap(tester, button(t.cancel));
      await tap(tester, find.byIcon(Icons.close));

      // Profile, then log out.
      await tap(tester, find.byType(UserAvatar));
      await tap(tester, button(t.logout));
      expect(find.widgetWithText(ElevatedButton, t.login), findsOneWidget);
      expect(server.requests, contains('POST /api/accounts/logout/'));
      await closeApp(tester);
    });
  }

  testWidgets('declining the terms loads nothing else', (tester) async {
    useScreen(tester, screens.first);
    await tester.pumpWidget(const EconomatApp());
    await tester.pumpAndSettle();
    await tap(tester, button(t.declineLabel));
    expect(find.text(t.termsDeclined), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(server.requests, ['GET /api/health/ready', 'GET /api/system/settings/public/']);
    await closeApp(tester);
  });

  testWidgets('terms asked again in the middle of a session, then accepted', (tester) async {
    useScreen(tester, screens.first);
    var accepted = false;
    server.routes['GET /api/stock/summary/'] =
        (_) => accepted ? (200, summary) : (403, {'detail': '', 'code': 'terms_not_accepted'});
    server.routes['POST /api/accounts/terms/'] = (_) {
      accepted = true;
      return (200, {'terms': {'version': '1', 'accepted': true}});
    };
    await startAndSignIn(tester);
    expect(find.text(t.termsTitle), findsOneWidget);
    await tap(tester, button(t.acceptLabel));
    expect(find.text('Poulet fermier désossé'), findsWidgets);
    await closeApp(tester);
  });

  testWidgets('an old app version shows the update screen', (tester) async {
    useScreen(tester, screens.first);
    server.routes['GET /api/system/settings/public/'] =
        (_) => (426, {'detail': '', 'code': 'app_update_required', 'min_version': '2.0.0'});
    await tester.pumpWidget(const EconomatApp());
    await tester.pumpAndSettle();
    expect(find.text(t.updateRequiredTitle), findsOneWidget);
    expect(find.text(t.updateRequiredMessage('2.0.0', '0.7.54')), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('after a reset, the settings sections keep their messages', (tester) async {
    useScreen(tester, screens.first);
    server.routes['POST /api/system/reset/'] =
        (_) => (200, {'code': 'reset_done', 'removed_users': 6, 'admins_kept': 1});
    await startAndSignIn(tester);
    await tap(tester, find.byIcon(Icons.settings_outlined));
    final backup = find.byWidgetPredicate((w) => '${w.runtimeType}' == '_BackupSection');
    final before = tester.state(backup);

    await tester.enterText(find.widgetWithText(TextField, t.resetConfirmHint), 'RESET');
    await tester.pumpAndSettle();
    await tap(tester, button(t.resetAction));
    await tester.enterText(find.byType(TextField).last, 'a-good-password');
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(FilledButton, t.resetAction.toUpperCase()));

    expect(server.bodies['POST /api/system/reset/']!.single, '{"password":"a-good-password"}');
    expect(find.text(t.resetDone), findsOneWidget);
    // The same backup block as before: what it was showing is not lost.
    expect(tester.state(backup), same(before));
    await closeApp(tester);
  });

  testWidgets('the activation screen opens from sign-in and back', (tester) async {
    useScreen(tester, screens[1]); // small phone, large text
    await tester.pumpWidget(const EconomatApp());
    await tester.pumpAndSettle();
    await tap(tester, button(t.acceptLabel));
    await tap(tester, button(t.activateDeviceLink));
    expect(find.text(t.activateTemporaryNote), findsOneWidget);
    await tap(tester, button(t.backToLogin));
    expect(find.widgetWithText(ElevatedButton, t.login), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('an account without a password is asked to choose one', (tester) async {
    useScreen(tester, screens.first);
    server.routes['POST /api/accounts/login/'] = (_) => (403, {'detail': '', 'code': 'new_password_required'});
    server.routes['POST /api/accounts/restore-password/'] = (_) => (200, {'code': 'awaiting_approval'});
    await startAndSignIn(tester);
    expect(find.text(t.restoreAccountTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'a-good-password');
    await tester.enterText(find.byType(TextField).at(1), 'a-good-password');
    await tap(tester, find.widgetWithText(ElevatedButton, t.saveNewPassword));
    expect(find.text(t.restorePasswordSent), findsOneWidget);
    expect(server.bodies['POST /api/accounts/restore-password/']!.single, contains('"terms_version":"1"'));
    await closeApp(tester);
  });

  testWidgets('a cook sees the dashboard without what needs more rights', (tester) async {
    useScreen(tester, screens.first);
    final cook = userJson(id: 4, name: 'Ibrahima Sy', role: 'cook');
    server.routes['POST /api/accounts/login/'] = (_) => (200, {
      'user': cook, 'terms': {'version': '1', 'accepted': true},
      'access': fakeToken('a1'), 'refresh': 'refresh-1',
    });
    await startAndSignIn(tester);
    expect(find.text(t.kpiExpiringToday.toUpperCase()), findsOneWidget);
    expect(find.text(t.recentActivity), findsNothing);
    expect(find.byIcon(Icons.group_outlined), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
    expect(server.requests.where((r) => r.contains('/api/movements/') || r.contains('/api/deliveries/')), isEmpty);
    expect(server.requests, isNot(contains('GET /api/accounts/')));
    await closeApp(tester);
  });

  test('the last right cannot be unticked: an empty list would give the defaults back', () {
    expect(canToggleRight({'edit_stock'}, 'edit_stock'), isFalse);
    expect(canToggleRight({'edit_stock'}, 'view_history'), isTrue);
    expect(canToggleRight({'edit_stock', 'view_history'}, 'edit_stock'), isTrue);
    // Prices come with deliveries.
    expect(canToggleRight({'validate_deliveries', 'view_prices'}, 'view_prices'), isFalse);
    expect(canToggleRight({'validate_deliveries', 'view_prices'}, 'validate_deliveries'), isTrue);
  });

  test('photo crop of a tiny image stays inside it', () {
    expect(cropSide(20, 1), 20);
    expect(cropSide(20, 3), 20);
    expect(cropSide(1000, 1), 1000);
    expect(cropSide(1000, 2), 500);
    expect(cropSide(40, 3), 32);
  });
}
