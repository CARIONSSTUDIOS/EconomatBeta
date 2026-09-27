import 'package:economat/api/api_service.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/api/locale_notifier.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/dashboard_page.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';


class AppShell extends StatefulWidget {
  const AppShell ({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  final _pages = const [
    DashboardPage(),
    Center(child: Text('Livraison - to build')),
    Center(child: Text('Stock - to build')),
    Center(child: Text('Scan - to build')),
  ];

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

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: ValueListenableBuilder<Branding?>(
          valueListenable: brandingNotifier,
          builder: (_, brand, _) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: kLine)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(children: [
              Text((brand?.displayName ?? '').toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1)),
              const Spacer(),
              _IconChip(
                label: localeNotifier.value.languageCode.toUpperCase(),
                onTap: () => localeNotifier.value = localeNotifier.value.languageCode == 'fr' ? const Locale('en') : const Locale('fr'),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'logout') _logout();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'logout', child: Text(t.logout)),
                ],
                child: _IconChip(
                  label: (user != null && user.name.isNotEmpty) ? user.name[0].toUpperCase() : '?',
                ),
              ),
            ]),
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
          NavigationDestination(icon: const Icon(Icons.qr_code_scanner), label: t.navScan),
        ],
      ),
    );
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