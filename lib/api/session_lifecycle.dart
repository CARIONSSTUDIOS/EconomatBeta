import 'dart:async';

import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/photo_cache.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Same session lifecycle as the web:
/// - automatic logout after `session_idle_minutes` (public settings) without
///   any user activity;
/// - activity-gated heartbeat: every 4 min, only if the user did something
///   since the previous beat, so the server session stays alive while the
///   user works and is allowed to expire when they don't.
/// Started/stopped by main.dart when the user logs in/out. Renewing the
/// 30-minute access token is ApiClient's job.
class SessionLifecycle {
  SessionLifecycle._();
  static final instance = SessionLifecycle._();

  static const _checkEvery = Duration(seconds: 30);
  static const _heartbeatEvery = Duration(minutes: 4);

  Timer? _idleTimer;
  Timer? _heartbeatTimer;
  AppLifecycleListener? _appListener;
  DateTime _lastActivity = DateTime.now();
  bool _activeSinceBeat = true;
  bool _running = false;

  Duration get _idleWindow {
    final minutes = restaurantNotifier.value?.sessionIdleMinutes ?? 15;
    return Duration(minutes: minutes < 1 ? 1 : minutes);
  }

  void start() {
    if (_running) return;
    _running = true;
    _markActivity();
    // Global routes see every pointer event, including inside the side panels
    // (they live on the root navigator, outside AppShell).
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    HardwareKeyboard.instance.addHandler(_onKey);
    _idleTimer = Timer.periodic(_checkEvery, (_) => _checkIdle());
    _heartbeatTimer = Timer.periodic(_heartbeatEvery, (_) => _beat());
    // Timers are frozen while a phone app is in the background: check as soon
    // as it comes back.
    _appListener = AppLifecycleListener(onResume: _checkIdle);
  }

  void stop() {
    if (!_running) return;
    _running = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _idleTimer?.cancel();
    _heartbeatTimer?.cancel();
    _appListener?.dispose();
    _idleTimer = null;
    _heartbeatTimer = null;
    _appListener = null;
    // The next user starts with clean badges and no one else's photos.
    alertsNotifier.value = const [];
    pendingAccountsNotifier.value = 0;
    PhotoCache.clear();
  }

  void _markActivity() {
    _lastActivity = DateTime.now();
    _activeSinceBeat = true;
  }

  // Web ACTIVITY_EVENTS: pointerdown, keydown, mousemove, scroll, touchstart.
  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent ||
        event is PointerMoveEvent ||
        event is PointerHoverEvent ||
        event is PointerSignalEvent) {
      _markActivity();
    }
  }

  bool _onKey(KeyEvent event) {
    _markActivity();
    return false; // never consume the key
  }

  void _checkIdle() {
    if (!_running || sessionController.value == null) return;
    if (DateTime.now().difference(_lastActivity) >= _idleWindow) {
      logout(LogoutReason.inactivity);
    }
  }

  Future<void> _beat() async {
    if (!_activeSinceBeat || sessionController.value == null) return;
    _activeSinceBeat = false;
    try {
      await ApiService.refreshMe();
    } catch (_) {
      // A session that ended already logged out through ApiClient; anything
      // else (network) is retried at the next beat.
    }
  }

  /// Ends the session locally right away, then on the server in the
  /// background (web: fire-and-forget), so an unreachable server doesn't keep
  /// the user waiting. [reason] is shown on the login screen; null = voluntary.
  static Future<void> logout([LogoutReason? reason]) async {
    final session = sessionController.value;
    logoutReasonNotifier.value = reason;
    if (session == null) return;
    sessionController.value = null; // -> main.dart returns to AuthPage
    try {
      await ApiService.logout(token: session.accessToken);
    } catch (_) {
      // Already expired on the server (401) or offline: nothing else to do.
    }
  }
}