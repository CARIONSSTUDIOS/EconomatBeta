import 'dart:convert';

import 'package:economat/api/api_errors_handling/api_exception.dart';

/// The two kovo backup files (shared/backup/README.md, format version 2).
enum BackupKind {
  accounts('kovo-accounts', ApiError.notAnAccountsFile),
  data('kovo-data', ApiError.notADataFile);

  const BackupKind(this.format, this.wrongFile);
  final String format;

  /// What to say when the picked file is something else.
  final ApiError wrongFile;
}

/// A picked backup file. [text] is sent to the server exactly as read, so its
/// fingerprint still matches.
class BackupFile {
  const BackupFile({required this.text, required this.restaurantName});
  final String text;
  final String restaurantName;

  /// Throws an [ApiException] saying why the file can't be restored.
  factory BackupFile.read(List<int> bytes, BackupKind kind) {
    String text;
    Object? file;
    try {
      text = utf8.decode(bytes);
      if (text.startsWith('﻿')) text = text.substring(1);
      file = jsonDecode(text);
    } catch (_) {
      throw ApiException(kind.wrongFile);
    }
    if (file is Map && file['format'] == 'kovo-encrypted') throw const ApiException(ApiError.encryptedBackup);
    final header = file is Map ? file['header'] : null;
    if (header is! Map || header['format'] != kind.format) throw ApiException(kind.wrongFile);
    return BackupFile(text: text, restaurantName: header['restaurant_name']?.toString() ?? '');
  }
}

int _count(Object? value) => (value as num?)?.toInt() ?? 0;

/// Answer of the accounts restore (also its dry run, shown before confirming).
class AccountsRestoreResult {
  const AccountsRestoreResult({required this.created, required this.kept, required this.invalid});
  final int created;
  final int kept;
  final int invalid;

  factory AccountsRestoreResult.fromJson(Map<String, dynamic> json) => AccountsRestoreResult(
    created: _count(json['created']),
    kept: _count(json['kept']),
    invalid: _count(json['invalid']),
  );
}

/// Answer of the data restore (also its dry run).
class DataRestoreResult {
  const DataRestoreResult({
    required this.counts, required this.skipped, required this.missingPeople, required this.missingNames,
  });

  /// Rows per table: locations, categories, suppliers, articles, deliveries, lots, movements.
  final Map<String, int> counts;

  /// Incomplete rows that will be left out.
  final int skipped;

  /// People the file mentions who have no account here (accounts not restored).
  final int missingPeople;
  final List<String> missingNames;

  int count(String table) => counts[table] ?? 0;

  static Map<String, int> _ints(Object? map) => {
    for (final e in (map as Map? ?? const {}).entries) e.key.toString(): _count(e.value),
  };

  factory DataRestoreResult.fromJson(Map<String, dynamic> json) {
    final missing = json['missing_people'] as Map? ?? const {};
    return DataRestoreResult(
      counts: _ints(json['counts']),
      skipped: _ints(json['skipped']).values.fold(0, (a, b) => a + b),
      missingPeople: _count(missing['count']),
      missingNames: [for (final n in missing['names'] as List? ?? const []) n.toString()],
    );
  }
}