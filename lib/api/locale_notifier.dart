import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App language: French by default, like the web; the user's choice is
/// remembered on the device (web: localStorage).
final localeNotifier = ValueNotifier<Locale>(const Locale('fr'));

const _storageKey = 'locale';

/// Call once in main(), before runApp(): restores the saved language, then
/// saves every change.
Future<void> initLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    if (saved == 'fr' || saved == 'en') localeNotifier.value = Locale(saved!);
    localeNotifier.addListener(() => prefs.setString(_storageKey, localeNotifier.value.languageCode));
  } catch (_) {
    // Storage unavailable: French, not remembered.
  }
}