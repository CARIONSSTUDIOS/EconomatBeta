import 'package:economat/api/utils/branding.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Label above a field (web `.field-label`).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text.toUpperCase(), style: labelStyle(size: 9.9).copyWith(letterSpacing: 2.2)),
  );
}

/// SIGN IN / REQUEST tabs: 48 px, line underneath and a 2 px ink bar that
/// slides under the active tab (web LoginView).
class AuthTabs extends StatelessWidget {
  const AuthTabs({super.key, required this.showLogin, required this.onChanged});
  final bool showLogin;
  final ValueChanged<bool> onChanged;

  Widget _tab(String label, bool selected, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Center(
          child: Text(
            label.toUpperCase(),
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 2.3, color: selected ? kInk : kFaint),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
      child: Stack(children: [
        Row(children: [
          _tab(t.signin, showLogin, () => onChanged(true)),
          _tab(t.signup, !showLogin, () => onChanged(false)),
        ]),
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: const Cubic(0.22, 1, 0.36, 1),
            alignment: showLogin ? Alignment.bottomLeft : Alignment.bottomRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(height: 2, color: kInk),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Brand block: eyebrow, restaurant name, rule, subtitle, 3 cells.
class BrandPanel extends StatelessWidget {
  const BrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    // Web h1: clamp(3rem, 8vw, 5.8rem), light, written as typed (no uppercase).
    final titleSize = (MediaQuery.sizeOf(context).width * 0.08).clamp(48.0, 92.8);

    return ValueListenableBuilder<Branding?>(
      valueListenable: brandingNotifier,
      builder: (_, brand, _) {
        final name = brand?.displayName ?? '';
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(t.brandEyebrow),
              const SizedBox(height: 24),
              if (name.isNotEmpty)
                Text(name, style: displayStyle(titleSize).copyWith(height: 0.95)),
              const SizedBox(height: 28),
              Container(width: 160, height: 1, color: kInk), // web .meander
              const SizedBox(height: 28),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Text(t.brandSubtitle, style: TextStyle(fontSize: 16, height: 1.6, color: kInkSoft)),
              ),
              const SizedBox(height: 40),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 448), child: const FeatureStrip()),
            ],
          ),
        );
      },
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
      decoration: BoxDecoration(color: kLine, border: Border.all(color: kLine)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 1),
              Expanded(
                child: Container(
                  color: kSurface,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$1, style: numericStyle(18)),
                      const SizedBox(height: 4),
                      Text(items[i].$2.toUpperCase(),
                          style: TextStyle(fontSize: 9.9, letterSpacing: 1.4, color: kMuted)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
