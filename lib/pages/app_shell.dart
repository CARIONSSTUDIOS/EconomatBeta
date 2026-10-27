import 'package:economat/api/api_service.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/session_lifecycle.dart';
import 'package:economat/api/stock_rules.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/api/locale_notifier.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/accounts_panel.dart';
import 'package:economat/pages/alerts_panel.dart';
import 'package:economat/pages/dashboard_page.dart';
import 'package:economat/pages/profile_panel.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/pages/settings_panel.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';


class AppShell extends StatefulWidget {
  const AppShell ({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  int pendingAccountsCount = 0;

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

  Future<void> _refreshAccountsBadge() async {
    final user = sessionController.value?.user;
    if (user?.isAdmin != true) return;
    try {
      final count = await ApiService.getPendingAccountsCount();
      if (!mounted) return;
      setState(() => pendingAccountsCount = count);
    } catch (_) {
      // No big deal for a simple badge
    }
  }

  // The bell badge follows stockAlertsNotifier (dashboard poll + alerts panel).
  Future<void> _openAlerts() => showAlertsPanel(context);

  Future<void> _openAccounts() async {
    await showAccountsPanel(context);
    _refreshAccountsBadge();
  }

  Future<void> _openSettings() async {
    await showSettingsPanel(context);
    // A database reset removes non-admin accounts: resync the badge.
    _refreshAccountsBadge();
  }

  Future<void> _openProfile() async {
    await showProfilePanel(context, onLogout: () {
      Navigator.of(context).pop(); // Closes the panel first
      _logout();
    });
  }

  Future<void> _logout() => SessionLifecycle.logout(); // voluntary: no notice

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = sessionController.value?.user;
    final topPadding = MediaQuery.of(context).padding.top;
    // Web parity: Delivery tab needs validate_deliveries, Settings needs
    // manage_categories or edit_thresholds (admins always pass).
    final canDeliver = user?.hasAnyPermission(const ['validate_deliveries']) ?? false;
    final canSettings = user?.hasAnyPermission(const ['manage_categories', 'edit_thresholds']) ?? false;
    final tabs = <({IconData icon, String label, Widget page})>[
      (icon: Icons.grid_view_outlined, label: t.navDashboard, page: const DashboardPage()),
      if (canDeliver)
        (icon: Icons.local_shipping_outlined, label: t.navDelivery, page: const Center(child: Text('Livraison - to build'))),
      (icon: Icons.inventory_2_outlined, label: t.navStock, page: const Center(child: Text('Stock - to build'))),
      (icon: Icons.camera_alt_outlined, label: t.navScan, page: const Center(child: Text('Scan - to build'))),
    ];
    final current = index.clamp(0, tabs.length - 1);
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 700;
      return Scaffold(
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(64 + topPadding),
          child: ValueListenableBuilder<Branding?>(
            valueListenable: brandingNotifier,
            builder: (_, brand, _) => Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: kLine)),
              ),
              padding: EdgeInsets.only(top: topPadding, left: wide ? 35 : 15, right: wide ? 35 :  15),
              child: SizedBox(
                height: 64,
                child: Row(children: [
                  Text((brand?.displayName ?? '').toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1)),
                  if (wide) ...[
                    const Spacer(),
                    _IconChip(
                      label: localeNotifier.value.languageCode.toUpperCase(),
                      onTap: () => localeNotifier.value = localeNotifier.value.languageCode == 'fr' ? const Locale('en') : const Locale('fr'),
                    ),
                    const SizedBox(width: 8),
                    _BellButton(onTap: _openAlerts),
                    const SizedBox(width: 8),
                    if (user?.isAdmin == true) ...[
                      _AccountsButton(
                        count: pendingAccountsCount,
                        onTap: _openAccounts,
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (canSettings) ...[
                      _SquareIconButton(
                        icon: Icons.settings_outlined,
                        onTap: _openSettings,
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (user != null) _ProfileMenu(user: user, onTap: _openProfile),
                  ],
                  if (!wide) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,

                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            _IconChip(
                              label: localeNotifier.value.languageCode.toUpperCase(),
                              onTap: () => localeNotifier.value = localeNotifier.value.languageCode == 'fr' ? const Locale('en') : const Locale('fr'),
                            ),
                            const SizedBox(width: 8),
                            _BellButton(onTap: _openAlerts),
                            const SizedBox(width: 8),
                            if (user?.isAdmin == true) ...[
                              _AccountsButton(
                                count: pendingAccountsCount,
                                onTap: _openAccounts,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (canSettings)
                              _SquareIconButton(
                                icon: Icons.settings_outlined,
                                onTap: _openSettings,
                              ),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (user != null) _ProfileMenu(user: user, onTap: _openProfile),
                  ],
                ]),
              ),
            ),
          ),
        ),
        body: IndexedStack(index: current, children: [for (final tab in tabs) tab.page]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: current,
          onDestinationSelected: (i) => setState(() => index = i),
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFF4F4F2),
          destinations: [
            for (final tab in tabs) NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          ],
        ),
      );
    });
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip ({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
  );
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton ({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      child: Icon(icon, size: 18, color: kInk),
    ),
  );
}

class _AccountsButton extends StatelessWidget {
  const _AccountsButton({required this.count, required this.onTap});
  final int count;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      child: Badge(
        backgroundColor: kPending,
        textColor: Colors.white,
        smallSize: 12, // ignoré ici (pas de dot), laissé pour cohérence
        largeSize: 19, // <- c'est CE paramètre qui change la taille du badge numéroté
        alignment: Alignment.topRight,
        offset: const Offset(15, -15),
        label: Text(count > 9 ? '9+' : '$count', style: const TextStyle(fontSize: 12)),
        isLabelVisible: count > 0,
        child: const Icon(Icons.group_outlined, size: 18, color: kInk),
      ),
    ),
  );
}

/// Badge = number of alerts in the alerts panel (web: alerts.length).
class _BellButton extends StatelessWidget {
  const _BellButton ({required this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<StockAlert>>(
    valueListenable: stockAlertsNotifier,
    builder: (context, alerts, _) => _bell(alerts.length),
  );

  Widget _bell(int count) => InkWell(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      child: Badge(
        backgroundColor: kInk,
        textColor: Colors.white,
        smallSize: 12,
        largeSize: 19,
        alignment: Alignment.topRight,
        offset: const Offset(15, -15),
        label: Text(count > 9 ? '9+' : '$count', style: const TextStyle(fontSize: 12)),
        isLabelVisible: count > 0,
        child: const Icon(Icons.notifications_none, size: 18, color: kInk),
      ),
    ),
  );
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({required this.user, required this.onTap});
  final CurrentUser user;
  final VoidCallback onTap;

  static String _roleLabel(AppLocalizations t, String role) => switch (role) {
    'admin' => t.roleAdmin,
    'econome' => t.roleSteward,
    'cook' => t.roleCook,
    _ => role,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final photo = user.photoUrl;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(border: Border.all(color: kLine)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          UserAvatar(photoUrl: photo, initials: initialsOf(user.name), size: 32),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(user.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(_roleLabel(t, user.role).toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1, color: kMuted)),
          ]),
          const SizedBox(width: 6),
          const Icon(Icons.keyboard_arrow_down, size: 18, color: kMuted),
        ]),
      ),
    );
  }
}