import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// The web's CSV: every cell quoted, `;` between them (what a French Excel
/// expects), with a byte order mark so accents are read right.
String csvText(List<List<Object?>> rows) {
  String cell(Object? value) {
    var text = value?.toString() ?? '';
    // A cell starting like a formula would be run by the spreadsheet.
    if (text.startsWith(RegExp(r'^[=+\-@\t\r]'))) text = "'$text";
    return '"${text.replaceAll('"', '""')}"';
  }

  return rows.map((row) => row.map(cell).join(';')).join('\r\n');
}

/// Asks where to save [rows] as [fileName]. Replaced by tests.
Future<bool> Function(String fileName, List<List<Object?>> rows) saveCsv = (fileName, rows) async {
  final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csvText(rows))]);
  final uri = await FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: 'text/csv');
  return uri != null || kIsWeb;
};