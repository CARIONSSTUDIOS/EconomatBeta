import 'package:economat/api/utils/branding.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Label above a field
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text.toUpperCase(),
      style: TextStyle(
          fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w500, color: kMuted
      ),
    ),
  );
}

/// SIGN IN / REQUEST tabs with underline
class AuthTabs extends StatelessWidget {
  const AuthTabs({super.key, required this.showLogin, required this.onChanged});
  final bool showLogin;
  final ValueChanged<bool> onChanged;

  Widget _tab(String label, bool selected, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: selected ? kInk : kLine, width: selected ? 2 : 1),
          ),
        ),
        child: Text(label.toUpperCase(),
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
              color: selected ? kInk : kMuted
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Row(children: [
      _tab(t.signin, showLogin, () => onChanged(true)),
      _tab(t.signup, !showLogin, () => onChanged(false)),
    ],);
  }
}

/// Left bloc : name, sub-title, 3 cells
class BrandPanel extends StatelessWidget {
  const BrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 800;

    return ValueListenableBuilder<Branding?>(
        valueListenable: brandingNotifier,
        builder: (_, brand, _) {
          final name = brand?.name ?? '';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.brandEyebrow.toUpperCase(),
                  style: TextStyle(fontSize: 11, letterSpacing: 3, color: kMuted)
              ),
              const SizedBox(height: 24),
              if (name.isNotEmpty)
                Text(name.toUpperCase(),
                    style: TextStyle(
                        fontSize: wide ? 64 : 44,
                        fontWeight: FontWeight.w200, height: 1.1
                    )
                ),
              const SizedBox(height: 24),
              Container(width: 160, height: 1, color: kInk),
              const SizedBox(height: 24),
              Text(t.brandSubtitle, style: TextStyle(fontSize: 16)),
              const SizedBox(height: 32),
              const FeatureStrip(),
            ],
          );
        }
    );
  }
}

class FeatureStrip extends StatelessWidget {
  const FeatureStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final items = [
      (t.featureLots, t.featureLotsSub),
      (t.featureQr, t.featureQrSub),
      (t.featureFefo, t.featureFefoSub),
    ];
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        border: Border.all(color: kLine),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, color: kLine),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$1, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(items[i].$2.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
                    ],
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}