import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// "YYYY-MM-DD" (a datetime string is cut to its date). null if unreadable.
DateTime? parseCivilDate(Object? value) {
  final s = value?.toString();
  if (s == null || s.length < 10) return null;
  final p = s.substring(0, 10).split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// The way the server writes a date in a query: "2026-12-11".
String civilDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Currency {
  const Currency({this.code = 'XOF', this.symbol = 'F CFA', this.decimals = 0, this.position = 'after'});

  final String code;
  final String symbol;
  final int decimals;
  final String position; // 'before' | 'after'

  factory Currency.fromJson(Object? json) {
    if (json is! Map) return const Currency();
    return Currency(
      code: json['code']?.toString() ?? 'XOF',
      symbol: json['symbol']?.toString() ?? '',
      decimals: (json['decimals'] as num?)?.toInt() ?? 0,
      position: json['position'] == 'before' ? 'before' : 'after',
    );
  }

  Map<String, dynamic> toJson() => {'code': code, 'symbol': symbol, 'decimals': decimals, 'position': position};

  /// "300 – 350 F CFA": the symbol once, and never cut from its number.
  String formatRange(Object? low, Object? high, [String? locale]) {
    final text = position == 'before' ? '${format(low, locale)} – ${_number(high, locale)}' : '${_number(low, locale)} – ${format(high, locale)}';
    return text.replaceFirst(' $symbol', '\u00a0$symbol');
  }

  String _number(Object? amount, String? locale) => NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals)
      .format(num.tryParse(amount?.toString() ?? '') ?? 0);

  /// The server sends amounts as text ("1250.00").
  String format(Object? amount, [String? locale]) {
    final number = num.tryParse(amount?.toString() ?? '') ?? 0;
    final text = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals).format(number);
    return position == 'before' ? '$symbol $text' : '$text $symbol';
  }
}

/// The restaurant's public settings (GET /api/system/settings/public/): what
/// the app needs before anyone signs in.
class RestaurantInfo {
  const RestaurantInfo({
    required this.name,
    required this.termsVersion,
    required this.today,
    this.language = 'fr',
    this.timeZone = 'UTC',
    this.currency = const Currency(),
    this.sessionIdleMinutes = 15,
    this.slug = '',
  });

  final String name;
  final String termsVersion;

  /// The date in the restaurant's time zone, from the server. Every date rule
  /// uses it: a device's clock can be wrong.
  final DateTime today;
  final String language;
  final String timeZone;
  final Currency currency;
  final int sessionIdleMinutes;

  /// The restaurant's address name: what its labels' QR codes start with.
  final String slug;

  factory RestaurantInfo.fromJson(Map<String, dynamic> json) => RestaurantInfo(
    name: json['name']?.toString() ?? '',
    termsVersion: json['terms_version'].toString(),
    today: parseCivilDate(json['today'])!,
    language: json['language']?.toString() ?? 'fr',
    timeZone: json['time_zone']?.toString() ?? 'UTC',
    currency: Currency.fromJson(json['currency']),
    sessionIdleMinutes: (json['session_idle_minutes'] as num?)?.toInt() ?? 15,
    slug: (json['restaurant'] as Map?)?['slug']?.toString() ?? '',
  );

  RestaurantInfo withToday(DateTime day) => RestaurantInfo(
    name: name, termsVersion: termsVersion, today: day, language: language,
    timeZone: timeZone, currency: currency, sessionIdleMinutes: sessionIdleMinutes, slug: slug,
  );
}

/// null until loaded at startup.
final restaurantNotifier = ValueNotifier<RestaurantInfo?>(null);

/// Keeps [RestaurantInfo.today] current from the answers that carry it (the
/// summary, the product list): an app left open overnight moves to the new day.
void noteServerToday(Object? value) {
  final day = parseCivilDate(value);
  final info = restaurantNotifier.value;
  if (day != null && info != null && day != info.today) restaurantNotifier.value = info.withToday(day);
}

/// Bumped after something replaces or reshapes the data (settings saved,
/// category edited, restore, reset): the dashboard reloads everything.
final dataChangedNotifier = ValueNotifier<int>(0);

void notifyDataChanged() => dataChangedNotifier.value++;