// Full rules of a category (GET/PATCH /api/categories/).
// The dashboard's `Category` only keeps what the alert rules need; the settings
// screen needs every rule field + copyWith/diff to drive the "unsaved changes" state.

class CategoryRules {
  const CategoryRules({
    required this.id,
    required this.name,
    required this.mode,
    required this.defaultThreshold,
    required this.criticalThreshold,
    required this.soonExpiresDays,
    this.autoExpirationDays,
    this.switchThreshold,
  });

  final int id;
  final String name;
  final String mode; // 'standard' | 'fefo' | 'multi_lots'
  final int defaultThreshold;
  final int criticalThreshold;
  final int soonExpiresDays;
  final int? autoExpirationDays; // null = expiry entered at delivery
  final int? switchThreshold; // only meaningful in 'multi_lots'

  bool get isMultiLots => mode == 'multi_lots';

  factory CategoryRules.fromJson(Map<String, dynamic> j) => CategoryRules(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    mode: j['mode']?.toString() ?? 'standard',
    defaultThreshold: (j['default_threshold'] as num?)?.toInt() ?? 0,
    criticalThreshold: (j['critical_threshold'] as num?)?.toInt() ?? 0,
    soonExpiresDays: (j['soon_expires_days'] as num?)?.toInt() ?? 0,
    autoExpirationDays: (j['auto_expiration_days'] as num?)?.toInt(),
    switchThreshold: (j['switch_threshold'] as num?)?.toInt(),
  );

  /// Editable rules only (the name is not edited on this screen).
  /// switch_threshold is sent only in multi-lots so that toggling the mode
  /// back and forth does not overwrite a value stored on the server.
  /// auto_expiration_days is only editable when the category already has one
  /// (web: CategorySettingsCard showAutoExpiration).
  Map<String, dynamic> toRulesJson() => {
    'mode': mode,
    'default_threshold': defaultThreshold,
    'critical_threshold': criticalThreshold,
    'soon_expires_days': soonExpiresDays,
    if (isMultiLots) 'switch_threshold': switchThreshold,
    if (autoExpirationDays != null) 'auto_expiration_days': autoExpirationDays,
  };

  CategoryRules copyWith({
    String? mode,
    int? defaultThreshold,
    int? criticalThreshold,
    int? soonExpiresDays,
    int? switchThreshold,
    int? autoExpirationDays,
  }) => CategoryRules(
    id: id,
    name: name,
    mode: mode ?? this.mode,
    defaultThreshold: defaultThreshold ?? this.defaultThreshold,
    criticalThreshold: criticalThreshold ?? this.criticalThreshold,
    soonExpiresDays: soonExpiresDays ?? this.soonExpiresDays,
    autoExpirationDays: autoExpirationDays ?? this.autoExpirationDays,
    switchThreshold: switchThreshold ?? this.switchThreshold,
  );

  bool sameRulesAs(CategoryRules o) =>
      mode == o.mode &&
          defaultThreshold == o.defaultThreshold &&
          criticalThreshold == o.criticalThreshold &&
          soonExpiresDays == o.soonExpiresDays &&
          autoExpirationDays == o.autoExpirationDays &&
          (!isMultiLots || switchThreshold == o.switchThreshold);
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

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
    id: j['id'] as int,
    name: j['name']?.toString() ?? '',
    contact: j['contact']?.toString(),
    email: j['email']?.toString(),
    phone: j['phone']?.toString(),
    isActive: j['is_active'] != false,
  );

  /// Create/update body. Empty optional fields are sent as null rather
  /// than "" so the database does not fill up with empty strings.
  static Map<String, dynamic> payload({
    required String name,
    required String contact,
    required String email,
    required String phone,
  }) {
    String? clean(String v) => v.trim().isEmpty ? null : v.trim();
    return {
      'name': name.trim(),
      'contact': clean(contact),
      'email': clean(email),
      'phone': clean(phone),
    };
  }
}
/// Answer of the data restore (also its dry run, shown before confirming).
class DataRestoreResult {
  const DataRestoreResult({
    required this.counts, required this.skipped, required this.missingPeople,
    required this.missingNames, this.brandName,
  });

  /// Rows per table: categories, suppliers, articles, batches, movements, deliveries, alerts.
  final Map<String, int> counts;

  /// Incomplete rows that will be left out.
  final int skipped;

  /// People the file mentions who have no account here (accounts not restored).
  final int missingPeople;
  final List<String> missingNames;

  /// Restaurant name in the file, if it had a custom one.
  final String? brandName;

  int count(String table) => counts[table] ?? 0;

  static Map<String, int> _ints(Object? map) => {
    for (final e in (map as Map? ?? const {}).entries) e.key.toString(): (e.value as num?)?.toInt() ?? 0,
  };

  factory DataRestoreResult.fromJson(Map<String, dynamic> json) {
    final missing = json['missing_people'] as Map? ?? const {};
    return DataRestoreResult(
      counts: _ints(json['counts']),
      skipped: _ints(json['skipped']).values.fold(0, (a, b) => a + b),
      missingPeople: (missing['count'] as num?)?.toInt() ?? 0,
      missingNames: [for (final n in missing['names'] as List? ?? const []) n.toString()],
      brandName: json['branding']?.toString(),
    );
  }
}