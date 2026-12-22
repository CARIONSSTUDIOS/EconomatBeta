// Each kovo answer the app uses, read into what the screens show.
import 'dart:convert';

import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/backup_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/terms_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_kovo.dart';

void main() {
  late FakeKovo server;
  setUp(() => server = useFakeKovo());

  test('public settings', () async {
    final info = await ApiService.getPublicSettings();
    expect(info.name, 'Le Carré');
    expect(info.termsVersion, '1');
    expect(info.today, DateTime(2026, 12, 11));
    expect(info.sessionIdleMinutes, 15);
    expect(info.currency.format('1250.00', 'en'), '1,250 F CFA');
    expect(restaurantNotifier.value, same(info));
  });

  test('login: tokens, user and effective rights; the accepted terms go along', () async {
    await rememberAcceptedTerms('1');
    final result = await ApiService.login(email: 'awa@lecarre.test', password: 'secret');
    expect(result.termsAccepted, isTrue);
    expect(result.session.user.name, 'Awa Diop');
    expect(result.session.user.isAdmin, isTrue);
    expect(result.session.refreshToken, isNotEmpty);
    expect(result.session.accessExpiresAt, isNotNull);
    expect(jsonDecode(server.bodies['POST /api/accounts/login/']!.single),
        {'email': 'awa@lecarre.test', 'password': 'secret', 'terms_version': '1'});
  });

  test('login refusals are read from the code, not the English text', () async {
    const refusals = {
      'invalid_credentials': ApiError.invalidCredentials,
      'new_password_required': ApiError.accountToRestore,
      'account_pending': ApiError.accountPending,
      'account_disabled': ApiError.accountDisabled,
      'account_rejected': ApiError.accountRejected,
      'awaiting_approval': ApiError.accountRestorePending,
      'throttled': ApiError.tooManyAttempts,
    };
    for (final MapEntry(key: code, value: error) in refusals.entries) {
      server.routes['POST /api/accounts/login/'] = (_) => (403, {'detail': 'whatever', 'code': code});
      await expectLater(
        ApiService.login(email: 'a@b.c', password: 'x'),
        throwsA(isA<ApiException>().having((e) => e.error, code, error)),
      );
    }
  });

  test('invalid fields', () {
    ApiError of(Map<String, dynamic> fields) =>
        ApiException.fromResponse(400, {'detail': 'Invalid input', 'code': 'invalid', 'fields': fields}).error;
    expect(of({'email': [{'message': 'x', 'code': 'email_taken'}]}), ApiError.emailAlreadyUsed);
    expect(of({'email': [{'message': 'x', 'code': 'invalid'}]}), ApiError.invalidEmail);
    expect(of({'password': [{'message': 'x', 'code': 'invalid'}]}), ApiError.passwordTooWeak);
    expect(of({'name': [{'message': 'x', 'code': 'blank'}]}), ApiError.emptyFields);
    expect(of({'name': [{'message': 'x', 'code': 'max_length'}]}), ApiError.valueTooLong);
    expect(ApiException.fromResponse(400, {'code': 'field_invalid', 'field': 'email'}).error, ApiError.invalidEmail);
    // A proxy page instead of JSON.
    expect(ApiException.fromResponse(502, const {}, fallback: ApiError.exportFailed).error, ApiError.exportFailed);
  });

  test('summary, alerts, products', () async {
    signIn();
    final summary = await ApiService.getSummary();
    expect(summary.products, 3);
    expect(summary.status('critical'), 1);
    expect(summary.expiringTomorrow, 2);
    expect(summary.needsAttention.first.quantity, 0);

    final alerts = await ApiService.getAlerts();
    expect(alerts.map((a) => a.kind), [
      AlertKind.expired, AlertKind.criticalStock, AlertKind.expiringSoon, AlertKind.lowStock, AlertKind.priceChange,
    ]);
    expect(alerts.first.priority, AlertPriority.blocking);
    expect(alerts.first.lotCode, 'LC-261101-7F3K');
    expect(alerts.first.quantity, 3);
    expect(alerts.where((a) => !a.read), hasLength(4));
    expect(alerts.last.priority, AlertPriority.suggestion);

    final articles = await ApiService.getArticles();
    expect(articles.map((a) => a.name), ['Poulet fermier désossé', 'Crème fraîche', 'Riz']);
  });

  test('an alert of a kind this version does not know is skipped', () async {
    signIn();
    server.routes['GET /api/alerts/'] = (_) => (200, [alertJson(9, 'something_new', 'urgent', {}), alerts.first]);
    expect(await ApiService.getAlerts(), hasLength(1));
  });

  test('history and deliveries, page by page', () async {
    signIn();
    server.routes['GET /api/movements/'] = (request) {
      final number = int.parse(request.url.queryParameters['page']!);
      return (200, page([movement], hasNext: number < 3, number: number));
    };
    final exits = await ApiService.getExitsOn(DateTime(2026, 12, 11));
    expect(exits, hasLength(3));
    expect(exits.first.articleName, 'Poulet fermier désossé');
    expect(server.requests.first, contains('type=kitchen_exit,loss&from=2026-12-11&to=2026-12-11&page=1'));

    final deliveries = await ApiService.getDeliveriesOn(DateTime(2026, 12, 11));
    expect(deliveries.single.lotCount, 2);
  });

  test('accounts', () async {
    signIn();
    final users = await ApiService.getUsers();
    expect(users, hasLength(7));
    expect(users.where((u) => u.awaitsAdmin).map((u) => u.status), ['restored', 'pending']);
    expect(users.last.hasPassword, isFalse);
    expect(await ApiService.getPendingAccountsCount(), 2);
  });

  test('a new account is sent without any password', () async {
    signIn();
    server.routes['POST /api/accounts/'] = (_) => (201, userJson(id: 9, status: 'to_restore', hasPassword: false));
    final ManagedUser created = await ApiService.createUser(name: 'N', email: 'n@x.test', role: 'cook');
    expect(created.status, 'to_restore');
    expect(jsonDecode(server.bodies['POST /api/accounts/']!.single), {'name': 'N', 'email': 'n@x.test', 'role': 'cook'});
  });

  test('categories: two modes, no multi-lot rules', () async {
    signIn();
    final list = await ApiService.getCategories();
    expect(list.map((c) => c.mode), ['fefo', 'standard']);
    expect(list.first.toRulesJson(), {
      'mode': 'fefo', 'default_threshold': 5, 'critical_threshold': 2,
      'soon_expires_days': 3, 'auto_expiration_days': 5,
    });
    // 0 days removes the automatic expiry (the server refuses 0).
    expect(list.first.copyWith(autoExpirationDays: 0).toRulesJson()['auto_expiration_days'], isNull);
  });

  test('suppliers: empty text means no value', () async {
    signIn();
    final Supplier supplier = (await ApiService.getSuppliers()).single;
    expect(supplier.phone, '+221 77 000 00 00');
    expect(supplier.contact, isNull);
    expect(supplier.email, isNull);
  });

  test('restaurant settings', () async {
    signIn();
    final settings = await ApiService.getSettings();
    expect(settings.lotCodePrefix, 'LC');
    expect(settings.historyRetentionDays, 365);
    expect(settings.timeZone, 'Africa/Dakar');
  });

  group('backup files', () {
    List<int> file(String format) => utf8.encode(
        '{"header": {"format": "$format", "version": 2, "restaurant_name": "Le Carré"}, "data": {"margin": 12.0}}');

    test('the right file is accepted, others are explained', () {
      expect(BackupFile.read(file('kovo-data'), BackupKind.data).restaurantName, 'Le Carré');
      void refused(List<int> bytes, ApiError error) => expect(
          () => BackupFile.read(bytes, BackupKind.data),
          throwsA(isA<ApiException>().having((e) => e.error, 'error', error)));
      refused(file('kovo-accounts'), ApiError.notADataFile);
      refused(utf8.encode('not json'), ApiError.notADataFile);
      refused(utf8.encode('{"format": "kovo-encrypted", "version": 1}'), ApiError.encryptedBackup);
    });

    test('a restore sends the file exactly as it was read', () async {
      signIn();
      server.routes['POST /api/backup/data/restore/'] = (_) => (200, {
        'dry_run': true,
        'counts': {'lots': 4, 'movements': 9},
        'skipped': {'lots': 1},
        'missing_people': {'count': 2, 'names': ['A', 'B']},
      });
      final backup = BackupFile.read(file('kovo-data'), BackupKind.data);
      final DataRestoreResult result = await ApiService.restoreData(backup, 'pw', dryRun: true, confirmName: 'Le Carré');
      expect(result.count('lots'), 4);
      expect(result.skipped, 1);
      expect(result.missingNames, ['A', 'B']);
      final sent = server.bodies['POST /api/backup/data/restore/']!.single;
      expect(sent, endsWith('"file":${backup.text}}'));
      expect(jsonDecode(sent)['confirm_restaurant_name'], 'Le Carré');
    });

    test('accounts preview, and another restaurant', () async {
      signIn();
      server.routes['POST /api/backup/accounts/restore/'] =
          (_) => (200, {'dry_run': true, 'created': 5, 'to_restore': 4, 'kept': 1, 'invalid': 0});
      final backup = BackupFile.read(file('kovo-accounts'), BackupKind.accounts);
      expect((await ApiService.restoreAccounts(backup, 'pw', dryRun: true)).created, 5);

      server.routes['POST /api/backup/accounts/restore/'] =
          (_) => (409, {'code': 'other_restaurant', 'detail': '', 'restaurant_name': 'Chez Awa'});
      await expectLater(
        ApiService.restoreAccounts(backup, 'pw', dryRun: true),
        throwsA(isA<ApiException>()
            .having((e) => e.error, 'error', ApiError.otherRestaurant)
            .having((e) => e.extra['restaurant_name'], 'name', 'Chez Awa')),
      );
    });
  });

  test('rights: an account may do what the server says, nothing is guessed', () {
    final cook = CurrentUser.fromJson(Map<String, dynamic>.from(userJson(role: 'cook')));
    expect(cook.hasAnyPermission(['edit_stock']), isTrue);
    expect(cook.hasAnyPermission(['view_history', 'validate_deliveries']), isFalse);
    expect(kAllAppPermissions, containsAll(['view_history', 'view_prices']));
    expect(kAllAppPermissions, isNot(contains('activate_lot')));
  });
}
