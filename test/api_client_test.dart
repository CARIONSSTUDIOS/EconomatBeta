import 'dart:async';

import 'package:economat/api/api_client.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_kovo.dart';

void main() {
  late FakeKovo server;
  setUp(() => server = useFakeKovo());

  Matcher failsWith(ApiError error) => throwsA(isA<ApiException>().having((e) => e.error, 'error', error));

  const refresh = 'POST /api/accounts/token/refresh/';
  const summaryRoute = 'GET /api/stock/summary/';

  /// Refuses the first token, as the server does once it has expired.
  Answer onlySecondToken(http.Request request) =>
      request.headers['Authorization'] == 'Bearer ${fakeToken('a2')}'
          ? (200, summary)
          : (401, {'detail': 'expired', 'code': 'token_not_valid'});

  test('every request carries the app version, signed or not', () async {
    await ApiService.getPublicSettings();
    signIn();
    await ApiService.getSummary();
    expect(server.headers.map((r) => r.headers['X-App-Version']), everyElement('0.7.54'));
    expect(server.headers.first.headers.containsKey('Authorization'), isFalse);
    expect(server.headers.last.headers['Authorization'], startsWith('Bearer '));
  });

  test('a 401 renews the token once and repeats the request', () async {
    signIn();
    server.routes[summaryRoute] = onlySecondToken;
    expect((await ApiService.getSummary()).products, 3);
    expect(server.requests, [summaryRoute, refresh, summaryRoute]);
    expect(sessionController.value!.accessToken, fakeToken('a2'));
    expect(sessionController.value!.refreshToken, 'refresh-1');
  });

  test('requests refused together share one renewal', () async {
    signIn();
    server.routes[summaryRoute] = onlySecondToken;
    await Future.wait([ApiService.getSummary(), ApiService.getSummary(), ApiService.getSummary()]);
    expect(server.requests.where((r) => r == refresh), hasLength(1));
  });

  test('a token about to expire is renewed before it is used', () async {
    signIn(tokenMinutes: 1);
    await ApiService.getSummary();
    expect(server.requests, [refresh, summaryRoute]);
  });

  test('logged out only when the renewal is refused', () async {
    signIn();
    server.routes[summaryRoute] = onlySecondToken;
    server.routes[refresh] = (_) => (401, {'detail': '', 'code': 'session_invalid'});
    await expectLater(ApiService.getSummary(), failsWith(ApiError.sessionExpired));
    expect(sessionController.value, isNull);
    expect(logoutReasonNotifier.value, LogoutReason.sessionExpired);
  });

  test('an idle session says so', () async {
    signIn(tokenMinutes: 1);
    server.routes[refresh] = (_) => (401, {'detail': '', 'code': 'session_expired'});
    await expectLater(ApiService.getSummary(), failsWith(ApiError.sessionExpired));
    expect(logoutReasonNotifier.value, LogoutReason.inactivity);
  });

  test('a network failure or a server error during renewal keeps the session', () async {
    signIn(tokenMinutes: 1);
    server.routes[refresh] = (_) => (500, {'detail': '', 'code': 'server_error'});
    await expectLater(ApiService.getSummary(), failsWith(ApiError.serverError));
    expect(sessionController.value, isNotNull);

    ApiClient.transport = MockClient((_) async => throw http.ClientException('offline'));
    await expectLater(ApiService.getSummary(), throwsA(isA<http.ClientException>()));
    expect(sessionController.value, isNotNull);
  });

  test('a request sent while the password changes waits for the new tokens', () async {
    signIn();
    final answer = Completer<void>();
    final inner = server.client;
    ApiClient.transport = MockClient((request) async {
      if (request.url.path == '/api/accounts/change-password/') await answer.future;
      return http.Response.fromStream(await inner.send(http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..body = request.body));
    });
    server.routes['POST /api/accounts/change-password/'] =
        (_) => (200, {'code': 'password_updated', 'access': fakeToken('a2'), 'refresh': 'refresh-2'});

    final change = ApiService.changeOwnPassword(current: 'old', newPassword: 'new-password');
    final other = ApiService.getSummary();
    await Future<void>.delayed(Duration.zero);
    answer.complete();
    await Future.wait([change, other]);

    expect(sessionController.value!.refreshToken, 'refresh-2');
    expect(server.headers.last.headers['Authorization'], 'Bearer ${fakeToken('a2')}');
  });

  test('terms_not_accepted: asks, then repeats the request', () async {
    signIn();
    var accepted = false;
    var asked = 0;
    ApiClient.onTermsRequired = () async {
      asked++;
      return accepted = true;
    };
    server.routes[summaryRoute] =
        (_) => accepted ? (200, summary) : (403, {'detail': '', 'code': 'terms_not_accepted'});
    expect((await ApiService.getSummary()).products, 3);
    expect(asked, 1);
  });

  test('terms declined: the request fails', () async {
    signIn();
    ApiClient.onTermsRequired = () async => false;
    server.routes[summaryRoute] = (_) => (403, {'detail': '', 'code': 'terms_not_accepted'});
    await expectLater(ApiService.getSummary(), failsWith(ApiError.termsNotAccepted));
  });

  test('426: the update screen is asked for', () async {
    server.routes['GET /api/system/settings/public/'] =
        (_) => (426, {'detail': 'Update the app', 'code': 'app_update_required', 'min_version': '2.0.0'});
    await expectLater(ApiService.getPublicSettings(), failsWith(ApiError.updateRequired));
    expect(updateRequiredNotifier.value, '2.0.0');
  });

  test('a release build refuses a server without HTTPS', () async {
    expect(serverAddressProblem('http://192.168.1.10:8000', release: true), ApiError.insecureUrl);
    expect(serverAddressProblem('', release: true), ApiError.insecureUrl);
    expect(serverAddressProblem('https://lecarre.kovo-app.net', release: true), isNull);
    expect(serverAddressProblem('http://127.0.0.1:8101', release: false), isNull);

    // The test build's address is plain HTTP: nothing at all is sent.
    ApiClient.releaseMode = true;
    await expectLater(ApiService.checkConnection(), failsWith(ApiError.insecureUrl));
    expect(server.requests, isEmpty);
  });

  test('a wrong password on a sensitive route does not end the session', () async {
    signIn();
    server.routes['POST /api/system/reset/'] = (_) => (403, {'detail': '', 'code': 'password_incorrect'});
    await expectLater(ApiService.resetDatabase('nope'), failsWith(ApiError.incorrectPassword));
    expect(sessionController.value, isNotNull);
  });
}
