// Shared by the screen tests: the app signed in against a fake kovo server.
import 'dart:io';

import 'package:economat/api/app_nav.dart';
import 'package:economat/api/session.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_kovo.dart';

final t = lookupAppLocalizations(const Locale('fr'));

const phone = Size(390, 844);
const desktop = Size(1440, 900);
const tabletLandscape = Size(1180, 820);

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

void useSize(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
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

/// Signs in as [user] (an admin by default) and opens [tab].
Future<void> startApp(WidgetTester tester, FakeKovo server, {Map<String, Object?>? user, AppTab? tab}) async {
  resetNavigation();
  if (user != null) {
    server.routes['POST /api/accounts/login/'] = (_) => (200, {
      'user': user, 'terms': {'version': '1', 'accepted': true},
      'access': fakeToken('a1'), 'refresh': 'refresh-1',
    });
    server.routes['GET /api/accounts/me/'] = (_) => (200, {'user': user, 'terms': {'version': '1', 'accepted': true}});
  }
  await tester.pumpWidget(const EconomatApp());
  await tester.pumpAndSettle();
  await tap(tester, button(t.acceptLabel));
  await tester.enterText(find.byType(TextField).at(0), 'awa@lecarre.test');
  await tester.enterText(find.byType(TextField).at(1), 'a-good-password');
  await tap(tester, find.widgetWithText(ElevatedButton, t.login));
  if (tab != null) {
    activeTab.value = tab;
    await tester.pumpAndSettle();
  }
}

/// Signs out and removes the app, so no timer is left running.
Future<void> closeApp(WidgetTester tester) async {
  sessionController.value = null;
  await tester.pumpAndSettle();
  await tester.pumpWidget(const SizedBox());
}
