import 'package:economat/api/api_client.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/main.dart' show ConnectionCheckPage;
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// The server answered `426 app_update_required`: nothing works until the app
/// is updated.
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key, required this.minVersion});
  final String minVersion;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.system_update_outlined, size: 48, color: kInk),
                const SizedBox(height: 16),
                Text(t.updateRequiredTitle, textAlign: TextAlign.center, style: displayStyle(24)),
                const SizedBox(height: 8),
                Text(
                  t.updateRequiredMessage(minVersion, ApiClient.appVersion ?? '?'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kMuted, height: 1.5),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      updateRequiredNotifier.value = null;
                      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ConnectionCheckPage()));
                    },
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(t.retry.toUpperCase()),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}