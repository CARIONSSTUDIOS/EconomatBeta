import 'package:economat/api/account_labels.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/session_lifecycle.dart';
import 'package:economat/api/locale_notifier.dart';
import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/accounts_panel.dart';
import 'package:economat/pages/alerts_panel.dart';
import 'package:economat/pages/dashboard_page.dart';
import 'package:economat/pages/profile_panel.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/pages/settings_panel.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

enum _Panel { alerts, accounts, settings, profile }

class AppShell extends StatefulWidget {
  const AppShell ({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  /// Panel currently open: its top-bar button is drawn filled (web `.is-active`).
  _Panel? openPanel;

  @override
  void initState() {
    super.initState();
    // The user object changes in place (photo, permissions): redraw the top bar.
    sessionController.addListener(_onSessionUpdated);
    _refreshAccountsBadge();
  }

  @override
  void dispose() {
    sessionController.removeListener(_onSessionUpdated);
    super.dispose();
  }

  void _onSessionUpdated() {
    if (mounted) setState(() {});
  }

  /// The badge itself listens to pendingAccountsNotifier (also refreshed by
  /// every dashboard poll), so it never goes stale.
  Future<void> _refreshAccountsBadge() async {
    final user = sessionController.value?.user;
    if (user?.isAdmin != true) return;
    try {
      pendingAccountsNotifier.value = await ApiService.getPendingAccountsCount();
    } catch (_) {
      // No big deal for a simple badge
    }
  }

  Future<void> _open(_Panel panel, Future<void> Function() show) async {
    setState(() => openPanel = panel);
    await show();
    if (mounted) setState(() => openPanel = null);
  }

  // The bell badge follows alertsNotifier (dashboard poll + alerts panel).
  Future<void> _openAlerts() => _open(_Panel.alerts, () => showAlertsPanel(context));

  Future<void> _openAccounts() async {
    await _open(_Panel.accounts, () => showAccountsPanel(context));
    _refreshAccountsBadge();
  }

  Future<void> _openSettings() async {
    await _open(_Panel.settings, () => showSettingsPanel(context));
    // A database reset removes non-admin accounts: resync the badge.
    _refreshAccountsBadge();
  }

  Future<void> _openProfile() => _open(_Panel.profile, () => showProfilePanel(context, onLogout: () {
    Navigator.of(context).pop(); // Closes the panel first
    _logout();
  }));

  Future<void> _logout() => SessionLifecycle.logout(); // voluntary: no notice

  void _toggleLocale() =>
      localeNotifier.value = localeNotifier.value.languageCode == 'fr' ? const Locale('en') : const Locale('fr');

  void _select(int i) => setState(() => index = i);

  /// Web parity: the Delivery tab needs validate_deliveries.
  List<({IconData icon, String label, Widget page})> _tabs(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final canDeliver = sessionController.value?.user.hasAnyPermission(const ['validate_deliveries']) ?? false;
    return [
      (icon: Icons.grid_view_outlined, label: t.navDashboard, page: const DashboardPage()),
      if (canDeliver)
        (icon: Icons.local_shipping_outlined, label: t.navDelivery, page: const Center(child: Text('Livraison - to build'))),
      (icon: Icons.inventory_2_outlined, label: t.navStock, page: const Center(child: Text('Stock - to build'))),
      (icon: Icons.camera_alt_outlined, label: t.navScan, page: const Center(child: Text('Scan - to build'))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // iPhone Duo: iOS keeps a full-height column on the camera side for its
    // vertical bars. The navigation goes there, under the clock, and the
    // rest of the screen is laid out as if the column weren't there.
    final column = verticalBarColumn(context);
    if (column == null) return _screen(context, null);
    final tabs = _tabs(context);
    final rail = AppSideNav(
      items: [for (final tab in tabs) (icon: tab.icon, label: tab.label)],
      selected: index.clamp(0, tabs.length - 1),
      onSelected: _select,
      column: column,
    );
    final content = Expanded(
      child: besideColumn(context, column, child: Builder(builder: (context) => _screen(context, column))),
    );
    return Material(color: kPaper, child: Row(children: column.onRight ? [content, rail] : [rail, content]));
  }

  /// Top bar, pages and navigation (none when [column] holds it), laid out
  /// in [context]'s MediaQuery.
  Widget _screen(BuildContext context, BarColumn? column) {
    final t = AppLocalizations.of(context)!;
    final user = sessionController.value?.user;
    // Web parity: Settings needs manage_categories or edit_thresholds (admins always pass).
    final canSettings = user?.hasAnyPermission(const ['manage_categories', 'edit_thresholds']) ?? false;
    final tabs = _tabs(context);
    final current = index.clamp(0, tabs.length - 1);
    final navItems = [for (final tab in tabs) (icon: tab.icon, label: tab.label)];

    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final padding = MediaQuery.paddingOf(context);
    final topPadding = padding.top;
    // Phone sideways: shorter top bar and a side rail instead of the bottom bar.
    final landscape = isCompactLandscape(size);
    final railInBody = landscape && column == null;
    final barHeight = landscape ? 56.0 : 72.0;
    // Dual screen: the brand stays on the left screen.
    final hinge = verticalHinge(context);
    final compact = width < 768; // web @media (max-width: 767px)
    final sidePadding = (width * 0.04).clamp(16.0, 48.0); // web clamp(1rem, 4vw, 3rem)
    // Web `sm:` breakpoint. Dual screen: the buttons sit on the right screen,
    // with the name + role only if they fit there (about 450 px with them).
    final showNames = width >= 640 && (hinge == null || width - hinge.right - sidePadding - padding.right >= 450);
    final buttonSize = compact ? 37.0 : 42.0;
    final isFr = localeNotifier.value.languageCode == 'fr';
    // Pages stay clear of the side insets (camera side when held sideways);
    // the rail, when there, already covers the left one.
    final pages = SafeArea(
      top: false,
      bottom: false,
      left: !railInBody,
      child: IndexedStack(index: current, children: [for (final tab in tabs) tab.page]),
    );

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(barHeight + topPadding),
        child: ValueListenableBuilder<RestaurantInfo?>(
          valueListenable: restaurantNotifier,
          builder: (_, brand, _) => Container(
            decoration: BoxDecoration(
              color: kPaper,
              border: Border(bottom: BorderSide(color: kLine)),
            ),
            // Side insets: camera side when held sideways, iPhone Duo clock.
            padding: EdgeInsets.only(top: topPadding, left: sidePadding + padding.left, right: sidePadding + padding.right),
            child: SizedBox(
              height: barHeight,
              child: Row(children: [
                // Brand (web .topbar-brand) + "Économat" eyebrow from `sm:`.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: hinge != null ? hinge.left - padding.left - sidePadding - 12 : double.infinity),
                      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        Flexible(
                          child: Text(
                            (brand?.name ?? '').toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 14.5 : 16.8,
                              fontWeight: FontWeight.w500,
                              letterSpacing: compact ? 2.9 : 5.7,
                            ),
                          ),
                        ),
                        if (showNames) ...[
                          const SizedBox(width: 8),
                          Text(t.brandEyebrow.toUpperCase(), style: labelStyle(size: 9.3).copyWith(letterSpacing: 1.7)),
                        ],
                      ]),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Language: shows the language it switches TO (web and login page).
                SquareIconButton(
                  label: isFr ? 'EN' : 'FR',
                  size: buttonSize,
                  tooltip: isFr ? 'Switch to English' : 'Passer en français',
                  onTap: _toggleLocale,
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<List<StockAlert>>(
                  valueListenable: alertsNotifier,
                  builder: (_, alerts, _) => SquareIconButton(
                    icon: Icons.notifications_none,
                    size: buttonSize,
                    badge: alerts.where((a) => !a.read).length,
                    active: openPanel == _Panel.alerts,
                    tooltip: t.alertsEyebrow,
                    onTap: _openAlerts,
                  ),
                ),
                if (user?.isAdmin == true) ...[
                  const SizedBox(width: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: pendingAccountsNotifier,
                    builder: (_, pending, _) => SquareIconButton(
                      icon: Icons.group_outlined,
                      size: buttonSize,
                      badge: pending,
                      badgeColor: kPending,
                      active: openPanel == _Panel.accounts,
                      tooltip: t.accountsEyebrow,
                      onTap: _openAccounts,
                    ),
                  ),
                ],
                if (canSettings) ...[
                  const SizedBox(width: 8),
                  SquareIconButton(
                    icon: Icons.settings_outlined,
                    size: buttonSize,
                    active: openPanel == _Panel.settings,
                    tooltip: t.settings,
                    onTap: _openSettings,
                  ),
                ],
                if (user != null) ...[
                  const SizedBox(width: 12),
                  _ProfileButton(
                    user: user,
                    height: buttonSize,
                    showName: showNames,
                    active: openPanel == _Panel.profile,
                    onTap: _openProfile,
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
      body: railInBody
          ? Row(children: [
        AppSideNav(items: navItems, selected: current, onSelected: _select),
        Expanded(child: pages),
      ])
          : pages,
      bottomNavigationBar: landscape || column != null
          ? null
          : AppBottomNav(items: navItems, selected: current, onSelected: _select),
    );
  }
}

/// Web profile button: avatar, then name + role from `sm:`, chevron.
/// Filled ink while the profile panel is open.
class _ProfileButton extends StatefulWidget {
  const _ProfileButton({
    required this.user, required this.height, required this.showName,
    required this.active, required this.onTap,
  });
  final CurrentUser user;
  final double height;
  final bool showName;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_ProfileButton> createState() => _ProfileButtonState();
}

class _ProfileButtonState extends State<_ProfileButton> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = widget.user;
    final active = widget.active;
    final fg = active ? kOnInk : kInk;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          // Minimum, not fixed: with large text the name + role need more room.
          constraints: BoxConstraints(minHeight: widget.height),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: active ? kInk : Colors.transparent,
            border: Border.all(color: active || hovered ? kInk : kLine),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            UserAvatar(userId: user.id, photoEtag: user.photoEtag, initials: initialsOf(user.name), size: 28),
            if (widget.showName) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w600, height: 1.2, color: fg)),
                  Text(roleLabel(t, user.role).toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9.3, letterSpacing: 1.5, color: active ? kOnInk.withValues(alpha: 0.7) : kMuted)),
                ]),
              ),
              const SizedBox(width: 6),
              Icon(Icons.keyboard_arrow_down, size: 15, color: active ? kOnInk : kMuted),
            ],
          ]),
        ),
      ),
    );
  }
}