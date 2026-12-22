import 'dart:convert';
import 'dart:io';

import 'package:economat/api/activation.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_kovo.dart';

/// A well-formed key (from kovo's shared/activation/key_cases.json).
const key = 'KOVO-7F3K-Q9PD-2XWM-HB4T-R8N3';

void main() {
  late FakeKovo server;
  setUp(() {
    server = useFakeKovo();
    server.routes['POST /api/activate/'] = (_) => (201, {
      'restaurant': {'id': 'r_1', 'slug': 'lecarre', 'name': 'Le Carré', 'url': 'https://lecarre.kovo-app.net'},
      'activation': {'id': 'a_1', 'locate_secret': 's'},
      'enrolment': {'token': 'enrol-token', 'expires_in': 600},
    });
    server.routes['POST /api/devices/enrol/'] =
        (_) => (201, {'device': {'id': 'dv_abc'}, 'credential': 'dv_abc.secret'});
  });

  Matcher failsWith(ApiError error) => throwsA(isA<ApiException>().having((e) => e.error, 'error', error));
  Future<void> activate([String typed = key]) => activateDevice(key: typed, name: 'Cuisine', platform: 'android');

  test('typing mistakes are caught on the device', () {
    expect(readActivationKey(key).chars, '7F3KQ9PD2XWMHB4TR8N3');
    expect(readActivationKey('kovo 7f3k q9pd 2xwm hb4t r8n3').chars, '7F3KQ9PD2XWMHB4TR8N3');
    expect(readActivationKey('KOVO-7F3K-QAPD-2XWM-HB4T-R8N3').problem, 'check');
    expect(readActivationKey('KOVO-7F3K-Q9PO-2XWM-HB4T-R8N3').problem, 'character');
    expect(readActivationKey('KOVO-7F3K').problem, 'length');
  });

  // The cases the console passes too. The folder isn't in git: skipped without it.
  final shared = File('kovo-server/shared/activation/key_cases.json');
  test('every shared key case', () {
    final cases = jsonDecode(shared.readAsStringSync()) as Map<String, dynamic>;
    for (final c in cases['valid'] as List) {
      expect(readActivationKey(c['input'] as String).chars, c['chars'], reason: '${c['input']}');
    }
    for (final c in cases['invalid'] as List) {
      expect(readActivationKey(c['input'] as String).problem, c['problem'], reason: '${c['input']}');
    }
  }, skip: shared.existsSync() ? false : 'kovo-server/ is not here');

  test('activate, then sign in with the device credential', () async {
    await ApiService.login(email: 'a@b.c', password: 'x');
    expect(server.headers.last.headers.containsKey('X-Kovo-Device'), isFalse);

    await activate();
    expect(jsonDecode(server.bodies['POST /api/activate/']!.single)['device'],
        {'name': 'Cuisine', 'platform': 'android', 'app_version': '0.7.54'});
    expect(jsonDecode(server.bodies['POST /api/devices/enrol/']!.single), {'token': 'enrol-token'});
    expect((await loadDeviceActivation())!.name, 'Cuisine');

    await ApiService.login(email: 'a@b.c', password: 'x');
    expect(server.headers.last.headers['X-Kovo-Device'], 'dv_abc.secret');
  });

  test('a mistyped key is never sent', () async {
    await expectLater(activate('KOVO-7F3K'), failsWith(ApiError.activationKeyTypo));
    expect(server.requests, isEmpty);
  });

  test("another restaurant's key is not enrolled here", () async {
    server.routes['POST /api/activate/'] = (_) => (201, {
      'restaurant': {'id': 'r_other', 'name': 'Chez Awa'},
      'enrolment': {'token': 't'},
    });
    await expectLater(activate(), failsWith(ApiError.activationOtherRestaurant));
    expect(server.requests, isNot(contains('POST /api/devices/enrol/')));
    expect(await loadDeviceActivation(), isNull);
  });

  test('a server without enrolment says so', () async {
    server.routes['POST /api/devices/enrol/'] = (_) => (403, {'detail': '', 'code': 'enrolment_closed'});
    await expectLater(activate(), failsWith(ApiError.activationUnavailable));
  });

  test('a revoked device forgets its activation', () async {
    await activate();
    server.routes['POST /api/accounts/login/'] = (_) => (401, {'detail': '', 'code': 'device_revoked'});
    await expectLater(ApiService.login(email: 'a@b.c', password: 'x'), failsWith(ApiError.deviceRemoved));
    expect(await loadDeviceActivation(), isNull);
  });
}
