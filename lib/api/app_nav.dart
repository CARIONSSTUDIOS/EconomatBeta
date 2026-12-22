import 'package:flutter/foundation.dart';

/// The six pages, in the web's order.
enum AppTab { dashboard, delivery, stock, inventory, history, scan }

/// "Show me this": a page, and what to open on it.
class NavRequest {
  const NavRequest(this.tab, {this.articleId, this.lotCode});
  final AppTab tab;

  /// Stock: the product to open. Inventory: the product to compare prices of.
  final int? articleId;

  /// Scan: the lot to read.
  final String? lotCode;
}

/// The page on screen.
final activeTab = ValueNotifier<AppTab>(AppTab.dashboard);

/// The request a page hasn't taken yet (the target page may not be built).
final navRequest = ValueNotifier<NavRequest?>(null);

void openTab(AppTab tab, {int? articleId, String? lotCode}) {
  navRequest.value = NavRequest(tab, articleId: articleId, lotCode: lotCode);
  activeTab.value = tab;
}

/// Back to the dashboard, nothing pending (sign-out).
void resetNavigation() {
  navRequest.value = null;
  activeTab.value = AppTab.dashboard;
}