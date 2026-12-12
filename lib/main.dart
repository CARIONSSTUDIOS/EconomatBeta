import 'dart:io' show Platform;

import 'package:economat/api/api_client.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/session_lifecycle.dart';
import 'package:economat/api/terms_store.dart';
import 'package:economat/api/theme_mode_controller.dart';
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
import 'pages/terms_page.dart';
import 'pages/update_required_page.dart';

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
  Future<bool>? _termsScreen;

  @override
  void initState() {
    super.initState();
    sessionController.addListener(_onSessionChanged);
    updateRequiredNotifier.addListener(_onUpdateRequired);
    ApiClient.onTermsRequired = _askForTerms;
  }

  @override
  void dispose() {
    sessionController.removeListener(_onSessionChanged);
    updateRequiredNotifier.removeListener(_onUpdateRequired);
    ApiClient.onTermsRequired = null;
    super.dispose();
  }

  /// The server refused something until the terms are accepted. Several
  /// requests can ask at once: one screen answers them all.
  Future<bool> _askForTerms() => _termsScreen ??= _showTerms().whenComplete(() => _termsScreen = null);

  Future<bool> _showTerms() async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return false;
    try {
      await ApiService.getPublicSettings(); // the version to accept now
    } catch (_) {
      // Offline: the version already known.
    }
    final version = restaurantNotifier.value?.termsVersion;
    if (version == null) return false;
    final accepted = await navigator.push<bool>(MaterialPageRoute(
      builder: (context) => TermsPage(
        version: version,
        onAccept: () => Navigator.of(context).pop(true),
        onDecline: () => Navigator.of(context).pop(false),
      ),
    ));
    if (accepted != true) {
      // Declined: signed out (nothing to do if not signed in).
      if (sessionController.value != null) SessionLifecycle.logout();
      return false;
    }
    await rememberAcceptedTerms(version);
    if (sessionController.value != null) {
      try {
        await ApiService.acceptTerms(version);
      } catch (_) {
        return false; // asked again at the next request
      }
    }
    return true;
  }

  void _onUpdateRequired() {
    final minVersion = updateRequiredNotifier.value;
    if (minVersion == null) return;
    sessionController.value = null;
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => UpdateRequiredPage(minVersion: minVersion)),
      (route) => false,
    );
  }

  /// Single switching point: connected -> AppShell, disconnected -> AuthPage.
  /// Triggered by both voluntary logout and server-side session
  /// invalidation (see ApiClient), from anywhere.
  void _onSessionChanged() {
    final loggedIn = sessionController.value != null;
    // Token renewal or user refresh (photo, rights) also notify: only react
    // when the user actually logs in or out.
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
      // Name, today, idle minutes and the terms version.
      final restaurant = await ApiService.getPublicSettings();
      final accepted = await acceptedTermsVersion();

      if (!mounted) return;
      final version = restaurant.termsVersion;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => accepted == version ? const AuthPage() : _firstTerms(version),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isChecking = false;
        error = e;
      });
    }
  }

  /// New device (or new terms): they come before the login screen.
  static Widget _firstTerms(String version) => Builder(
    builder: (context) => TermsPage(
      version: version,
      onAccept: () async {
        await rememberAcceptedTerms(version);
        if (context.mounted) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthPage()));
        }
      },
    ),
  );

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