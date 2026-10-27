import 'package:economat/api/api_service.dart';
import 'package:economat/api/session.dart';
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
  int unreadAlerts = 0;
  int pendingAccountsCount = 0;

  final _pages = const [
    DashboardPage(),
    Center(child: Text('Livraison - to build')),
    Center(child: Text('Stock - to build')),
    Center(child: Text('Scan - to build')),
  ];

  @override
  void initState() {
    super.initState();
    _refreshAlertsBadge();
    _refreshAccountsBadge();
  }

  Future<void> _refreshAlertsBadge() async {
    try {
      final alerts = await ApiService.getAlerts();
      if (!mounted) return;
      setState(() => unreadAlerts = alerts.where((a) => !a.read).length);
    } catch (_) {
      // It's no big deal for a simple badge.
    }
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

  Future<void> _openAlerts() async {
    await showAlertsPanel(context);
    _refreshAlertsBadge();
  }

  Future<void> _openAccounts() async {
    await showAccountsPanel(context);
    _refreshAccountsBadge();
  }

  Future<void> _openSettings() async {
    await showSettingsPanel(context);
    // A database reset removes alerts and non-admin accounts: resync the badges.
    _refreshAlertsBadge();
    _refreshAccountsBadge();
  }

  Future<void> _openProfile() async {
    await showProfilePanel(context, onLogout: () {
      Navigator.of(context).pop(); // Closes the panel first
      _logout();
    });
  }

  Future<void> _logout() async {
    try {
      await ApiService.logout();
    } catch (_) {
      // No big deal: we delete the local session in any case.
    } finally {
      sessionController.value = null; // -> main.dart returns to AuthPage
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = sessionController.value?.user;
    final topPadding = MediaQuery.of(context).padding.top;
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
                    _BellButton(count: unreadAlerts, onTap: _openAlerts),
                    const SizedBox(width: 8),
                    if (user?.isAdmin == true) ...[
                      _AccountsButton(
                        count: pendingAccountsCount,
                        onTap: _openAccounts,
                      ),
                      const SizedBox(width: 8),
                    ],
                    _SquareIconButton(
                      icon: Icons.settings_outlined,
                      onTap: _openSettings,
                    ),
                    const SizedBox(width: 8),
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
                            _BellButton(count: unreadAlerts, onTap: _openAlerts),
                            const SizedBox(width: 8),
                            if (user?.isAdmin == true) ...[
                              _AccountsButton(
                                count: pendingAccountsCount,
                                onTap: _openAccounts,
                              ),
                              const SizedBox(width: 8),
                            ],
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
        body: IndexedStack(index: index, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFF4F4F2),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.grid_view_outlined), label: t.navDashboard),
            NavigationDestination(icon: const Icon(Icons.local_shipping_outlined), label: t.navDelivery),
            NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), label: t.navStock),
            NavigationDestination(icon: const Icon(Icons.camera_alt_outlined), label: t.navScan),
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

class _BellButton extends StatelessWidget {
  const _BellButton ({required this.count, required this.onTap});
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

class _PlaceholderScaffold extends StatelessWidget {
  const _PlaceholderScaffold ({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const Center(child: Text('to build')),
  );
}