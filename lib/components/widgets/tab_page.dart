import 'package:economat/api/app_nav.dart';
import 'package:economat/api/restaurant.dart';
import 'package:flutter/widgets.dart';

/// What the pages behind the navigation share: they stay built once visited,
/// so they reload when they come back on screen, when the app comes back to
/// the foreground, and after something reshaped the data ([dataChangedNotifier]).
mixin TabPage<T extends StatefulWidget> on State<T> {
  AppTab get tab;

  /// Loads again, keeping what's on screen meanwhile.
  Future<void> reload();

  /// Something asked for this page with a target (a product, a lot...).
  void onNavRequest(NavRequest request) {}

  bool get isOnScreen => activeTab.value == tab;

  bool _stale = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    activeTab.addListener(_onTab);
    navRequest.addListener(_onRequest);
    dataChangedNotifier.addListener(_onDataChanged);
    _lifecycle = AppLifecycleListener(onResume: () {
      if (isOnScreen) reload();
    });
    // After initState of the page itself.
    if (navRequest.value?.tab == tab) WidgetsBinding.instance.addPostFrameCallback((_) => _onRequest());
  }

  @override
  void dispose() {
    activeTab.removeListener(_onTab);
    navRequest.removeListener(_onRequest);
    dataChangedNotifier.removeListener(_onDataChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  void _onTab() {
    if (!mounted || !isOnScreen) return;
    _stale = false;
    reload();
  }

  void _onDataChanged() {
    if (isOnScreen) {
      reload();
    } else {
      _stale = true;
    }
  }

  void _onRequest() {
    final request = navRequest.value;
    if (!mounted || request == null || request.tab != tab) return;
    navRequest.value = null;
    onNavRequest(request);
  }

  /// true when the data changed while the page was off screen.
  bool get isStale => _stale;
}