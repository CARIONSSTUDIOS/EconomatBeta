import 'dart:io' show Platform;

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/session_lifecycle.dart';
import 'package:economat/api/theme_mode_controller.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/components/widgets/duo_bridge.dart';
import 'package:economat/theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:window_manager/window_manager.dart';
import 'l10n/app_localizations.dart';
import 'api/locale_notifier.dart';
import 'api/api_service.dart';
import 'pages/auth_page.dart';
import 'pages/app_shell.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// Largest text size the layouts are built and tested for (top and bottom
/// bars have fixed heights). The OS setting is followed up to this value.
const kMaxTextScale = 1.5;

/// Desktop: the window can't be made smaller than this.
const kMinWindowSize = Size(400, 600);

/// Wraps every screen (MaterialApp.builder): caps the OS text size and, on
/// an iPhone Duo, adds the fold to MediaQuery like Android does by itself.
Widget appBuilder(BuildContext context, Widget? child) => DuoScope(
  notifier: duoInfo,
  child: Builder(builder: (context) {
    final data = MediaQuery.of(context);
    final duo = DuoScope.of(context);
    return MediaQuery(
      data: data.copyWith(displayFeatures: [...data.displayFeatures, ...duo.displayFeatures]),
      child: MediaQuery.withClampedTextScaling(maxScaleFactor: kMaxTextScale, child: child!),
    );
  }),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
    await windowManager.ensureInitialized();
    await windowManager.setMinimumSize(kMinWindowSize);
  }
  await ThemeModeController.instance.init(); // saved light/dark choice
  await initLocale(); // saved language
  startDuoBridge(); // iPhone Duo fold and camera areas (iOS only)
  runApp(const EconomatApp());
}

class EconomatApp extends StatefulWidget {
  const EconomatApp ({super.key});
  @override
  State<EconomatApp> createState() => _EconomatAppState();
}

class _EconomatAppState extends State<EconomatApp> {
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    sessionController.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    sessionController.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// Single switching point: connected -> AppShell, disconnected -> AuthPage.
  /// Triggered by both voluntary logout and server-side session
  /// invalidation (see ApiService._send), from anywhere.
  void _onSessionChanged() {
    final loggedIn = sessionController.value != null;
    // Token rotation (password change) or user refresh (photo) also notify:
    // only react when the user actually logs in or out.
    if (loggedIn == _wasLoggedIn) return;
    _wasLoggedIn = loggedIn;
    if (loggedIn) {
      SessionLifecycle.instance.start();
    } else {
      SessionLifecycle.instance.stop();
    }
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => loggedIn ? const AppShell() : const AuthPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Theme first, then language: each rebuilds MaterialApp when it changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeModeController.instance.mode,
      builder: (_, themeMode, _) => ValueListenableBuilder<Locale>(
        valueListenable: localeNotifier,
        builder: (_, locale, _) => MaterialApp(
          navigatorKey: navigatorKey,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ConnectionCheckPage(),
          theme: buildTheme(AppPalette.light, Brightness.light),
          darkTheme: buildTheme(AppPalette.dark, Brightness.dark),
          themeMode: themeMode,
          builder: appBuilder,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}

class ConnectionCheckPage extends StatefulWidget {
  const ConnectionCheckPage ({super.key});
  @override
  State<ConnectionCheckPage> createState() => _ConnectionCheckPageState();
}

class _ConnectionCheckPageState extends State<ConnectionCheckPage> {
  Object? error;
  bool isChecking = true;

  @override
  void initState() {
    super.initState();
    checkServer();
  }

  Future<void> checkServer() async {
    setState(() {
      isChecking = true;
      error = null;
    });

    try {
      await ApiService.checkConnection();

      try {
        brandingNotifier.value = await ApiService.getBrand();
      } catch (_) {
        // No branding: the page is displayed without a name.
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthPage()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isChecking = false;
        error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: isChecking
              ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: kInk),
              const SizedBox(height: 16),
              Text(t.connectingToServer, style: TextStyle(color: kMuted)),
            ],
          )
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: kDanger),
              const SizedBox(height: 16),
              Text(t.serverUnreachableTitle, style: displayStyle(24)),
              const SizedBox(height: 8),
              // Localized reason (timeout, network, HTTP code...), never a raw exception.
              Text(error != null ? t.apiError(error!) : t.errorUnknown, textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: ElevatedButton.icon(
                  onPressed: checkServer,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: Text(t.retry.toUpperCase()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}