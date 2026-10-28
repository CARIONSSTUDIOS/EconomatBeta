import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light/dark theme, same behaviour as the web (page.tsx):
/// - follows the system theme (and its changes) until the user picks one;
/// - the user's choice (Settings > Appearance) is remembered on the device.
class ThemeModeController with WidgetsBindingObserver {
  ThemeModeController._();
  static final instance = ThemeModeController._();

  static const _storageKey = 'theme_mode';

  /// system = no manual choice yet.
  final mode = ValueNotifier<ThemeMode>(ThemeMode.system);

  bool get isDark => switch (mode.value) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
  };

  /// Call once in main(), before runApp().
  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_storageKey);
      mode.value = switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      // Storage unavailable: follow the system.
    }
  }

  Future<void> set(ThemeMode value) async {
    if (value == mode.value) return;
    mode.value = value;
    _rebuildEverything();
    try {
      await (await SharedPreferences.getInstance()).setString(_storageKey, value.name);
    } catch (_) {
      // Not remembered, but applied for this run.
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (mode.value == ThemeMode.system) _rebuildEverything();
  }

  /// The colors (kInk, kLine...) are read directly by the widgets, not
  /// through Theme.of(context), so a theme change must rebuild every widget,
  /// including `const` ones and the open panels. Same thing hot reload does.
  static void _rebuildEverything() {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }
    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}
