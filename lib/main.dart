import 'package:economat/api/session.dart';
import 'package:economat/api/session_lifecycle.dart';
import 'package:economat/api/theme_mode_controller.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'api/locale_notifier.dart';
import 'api/api_service.dart';
import 'pages/auth_page.dart';
import 'pages/app_shell.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeModeController.instance.init(); // saved light/dark choice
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
  String? errorMessage;
  bool isChecking = true;

  @override
  void initState() {
    super.initState();
    checkServer();
  }

  Future<void> checkServer() async {
    setState(() {
      isChecking = true;
      errorMessage = null;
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
    } catch (error) {
      if (!mounted) return;
      setState(() {
        isChecking = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: isChecking
              ? const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Connexion to the server...'),
            ],
          )
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 64, color: kDanger),
              const SizedBox(height: 16),
              const Text("Connexion to the server impossible", style: TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              Text(errorMessage ?? 'Unknown error', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: checkServer,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}