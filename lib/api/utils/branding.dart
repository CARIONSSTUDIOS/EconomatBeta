import 'package:flutter/foundation.dart';

class Branding {
  const Branding({
    required this.name,
    required this.defaultName,
    required this.isCustom,
    required this.sessionIdleMinutes,
  });

  final String name;
  final String defaultName;
  final bool isCustom;
  final int sessionIdleMinutes;

  factory Branding.fromJson(Map<String, dynamic> json) => Branding(
    name: json['name']?.toString() ?? '',
    defaultName: json['default_name']?.toString() ?? '',
    isCustom: json['is_custom'] == true,
    sessionIdleMinutes: (json['session_idle_minutes'] as num?)?.toInt() ?? 15,
  );

  String get displayName => name.isNotEmpty ? name : defaultName;
}

/// null as long as it's not loaded (or if the request failed)
final brandingNotifier = ValueNotifier<Branding?>(null);