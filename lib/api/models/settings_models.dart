import 'package:economat/api/restaurant.dart';
import 'package:economat/components/labels/label_format.dart';

/// A category and the stock rules its products share (GET/PATCH /api/categories/).
class CategoryRules {
  const CategoryRules({
    required this.id,
    required this.name,
    required this.mode,
    required this.defaultThreshold,
    required this.criticalThreshold,
    required this.soonExpiresDays,
    this.autoExpirationDays,
  });

  final int id;
  final String name;
  final String mode; // 'standard' | 'fefo'
  final int defaultThreshold;
  final int criticalThreshold;
  final int soonExpiresDays;
  final int? autoExpirationDays; // null = expiry entered at delivery

  factory CategoryRules.fromJson(Map<String, dynamic> j) => CategoryRules(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    mode: j['mode']?.toString() ?? 'standard',
    defaultThreshold: (j['default_threshold'] as num?)?.toInt() ?? 0,
    criticalThreshold: (j['critical_threshold'] as num?)?.toInt() ?? 0,
    soonExpiresDays: (j['soon_expires_days'] as num?)?.toInt() ?? 0,
    autoExpirationDays: (j['auto_expiration_days'] as num?)?.toInt(),
  );

  /// Editable rules only (the name is not edited on this screen).
  /// auto_expiration_days is only editable when the category already has one
  /// (web: CategorySettingsCard showAutoExpiration); 0 removes it.
  Map<String, dynamic> toRulesJson() => {
    'mode': mode,
    'default_threshold': defaultThreshold,
    'critical_threshold': criticalThreshold,
    'soon_expires_days': soonExpiresDays,
    if (autoExpirationDays != null) 'auto_expiration_days': autoExpirationDays == 0 ? null : autoExpirationDays,
  };

  CategoryRules copyWith({
    String? mode,
    int? defaultThreshold,
    int? criticalThreshold,
    int? soonExpiresDays,
    int? autoExpirationDays,
  }) => CategoryRules(
    id: id,
    name: name,
    mode: mode ?? this.mode,
    defaultThreshold: defaultThreshold ?? this.defaultThreshold,
    criticalThreshold: criticalThreshold ?? this.criticalThreshold,
    soonExpiresDays: soonExpiresDays ?? this.soonExpiresDays,
    autoExpirationDays: autoExpirationDays ?? this.autoExpirationDays,
  );

  bool sameRulesAs(CategoryRules o) =>
      mode == o.mode &&
          defaultThreshold == o.defaultThreshold &&
          criticalThreshold == o.criticalThreshold &&
          soonExpiresDays == o.soonExpiresDays &&
          autoExpirationDays == o.autoExpirationDays;
}

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.contact,
    this.email,
    this.phone,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String? contact;
  final String? email;
  final String? phone;
  final bool isActive;

  static String? _text(Object? v) => (v == null || v.toString().isEmpty) ? null : v.toString();

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    contact: _text(j['contact']),
    email: _text(j['email']),
    phone: _text(j['phone']),
    isActive: j['is_active'] != false,
  );

  /// Create/update body. An empty optional field is sent empty: that clears it.
  static Map<String, dynamic> payload({
    required String name,
    required String contact,
    required String email,
    required String phone,
  }) => {
    'name': name.trim(),
    'contact': contact.trim(),
    'email': email.trim(),
    'phone': phone.trim(),
  };
}

/// What an admin edits in Settings (GET/PATCH /api/system/settings/).
class RestaurantSettings {
  const RestaurantSettings({
    required this.name,
    required this.currency,
    required this.timeZone,
    required this.language,
    required this.lotCodePrefix,
    required this.historyRetentionDays,
    this.labelFormat = const LabelFormat(),
    this.support = const SupportAccess(),
  });

  final String name;
  final Currency currency;
  final String timeZone;
  final String language; // 'fr' | 'en'
  final String lotCodePrefix;
  final int historyRetentionDays;
  final LabelFormat labelFormat;
  final SupportAccess support;

  factory RestaurantSettings.fromJson(Map<String, dynamic> j) => RestaurantSettings(
    name: j['name']?.toString() ?? '',
    currency: Currency.fromJson(j['currency']),
    timeZone: j['time_zone']?.toString() ?? 'UTC',
    language: j['language']?.toString() ?? 'fr',
    lotCodePrefix: j['lot_code_prefix']?.toString() ?? '',
    historyRetentionDays: (j['history_retention_days'] as num?)?.toInt() ?? 365,
    labelFormat: LabelFormat.fromJson(j['label_format']),
    support: SupportAccess.fromJson(j['support_access']),
  );
}
/// The restaurant letting the Kovo team see its data (48 hours at a time).
class SupportAccess {
  const SupportAccess({this.open = false, this.until, this.reason = ''});
  final bool open;
  final DateTime? until;
  final String reason;

  factory SupportAccess.fromJson(Object? json) => json is! Map
      ? const SupportAccess()
      : SupportAccess(
          open: json['open'] == true,
          until: DateTime.tryParse(json['until']?.toString() ?? '')?.toLocal(),
          reason: json['reason']?.toString() ?? '',
        );
}

/// One line of the audit log (GET /api/system/audit/, admins).
class AuditEntry {
  const AuditEntry({required this.id, required this.at, required this.actor, required this.action, required this.target});
  final int id;
  final DateTime at;
  final String actor;

  /// 'account.created', 'device.revoked'...
  final String action;
  final String target;

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
    id: j['id'] as int,
    at: DateTime.parse(j['at'] as String).toLocal(),
    actor: (j['actor'] as Map?)?['name']?.toString() ?? '',
    action: j['action']?.toString() ?? '',
    target: (j['target'] as Map?)?['label']?.toString() ?? '',
  );
}

/// An activated device (GET /api/devices/, admins).
class Device {
  const Device({
    required this.id, required this.name, required this.platform, required this.appVersion,
    this.enrolledAt, this.lastSeenAt, this.revokedAt, this.revokedBy = '', this.signedIn = const [],
  });
  final String id;
  final String name;
  final String platform;
  final String appVersion;
  final DateTime? enrolledAt;
  final DateTime? lastSeenAt;
  final DateTime? revokedAt;
  final String revokedBy;
  final List<String> signedIn;

  static DateTime? _time(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

  factory Device.fromJson(Map<String, dynamic> j) => Device(
    id: j['id'].toString(),
    name: j['name']?.toString() ?? '',
    platform: j['platform']?.toString() ?? '',
    appVersion: j['app_version']?.toString() ?? '',
    enrolledAt: _time(j['enrolled_at']),
    lastSeenAt: _time(j['last_seen_at']),
    revokedAt: _time(j['revoked_at']),
    revokedBy: j['revoked_by']?.toString() ?? '',
    signedIn: [for (final u in j['signed_in'] as List? ?? const []) (u as Map)['name']?.toString() ?? ''],
  );
}