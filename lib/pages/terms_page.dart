import 'package:economat/api/locale_notifier.dart';
import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/auth_widgets.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/legal/terms_texts.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Terms of use + privacy notice, with Accept / Decline. Shown before anything
/// else on a new device, and again whenever the server asks for it
/// (`terms_not_accepted`).
class TermsPage extends StatefulWidget {
  const TermsPage({super.key, required this.version, required this.onAccept, this.onDecline});

  final String version;
  final VoidCallback onAccept;

  /// null: declining stays here, with nothing else loaded.
  final VoidCallback? onDecline;

  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  bool declined = false;

  void _decline() {
    if (widget.onDecline != null) {
      widget.onDecline!();
    } else {
      setState(() => declined = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isFr = Localizations.localeOf(context).languageCode == 'fr';

    final card = Container(
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      child: declined ? _declinedBody(t) : _termsBody(t, isFr),
    );

    // The only way out is one of the two buttons.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Stack(children: [
            LayoutBuilder(builder: (context, constraints) {
              final framed = Padding(
                // Top room for the language button.
                padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
                child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: card)),
              );
              // Dual screen: brand on the left screen, the terms on the right one.
              final hinge = verticalHinge(context);
              if (hinge != null && hinge.left < constraints.maxWidth) {
                return Row(children: [
                  SizedBox(
                    width: hinge.left,
                    child: const Center(child: SingleChildScrollView(padding: EdgeInsets.all(32), child: BrandPanel())),
                  ),
                  SizedBox(width: hinge.width),
                  Expanded(child: framed),
                ]);
              }
              return framed;
            }),
            Positioned(
              top: 16,
              right: 16,
              child: SquareIconButton(
                label: isFr ? 'EN' : 'FR',
                size: 40,
                tooltip: isFr ? 'Switch to English' : 'Passer en français',
                onTap: () => localeNotifier.value = isFr ? const Locale('en') : const Locale('fr'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _termsBody(AppLocalizations t, bool isFr) => Column(mainAxisSize: MainAxisSize.min, children: [
    Flexible(
      child: Scrollbar(
        child: SingleChildScrollView(
          primary: true,
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Eyebrow(t.termsVersionLabel(widget.version)),
            const SizedBox(height: 8),
            Text(t.termsTitle, style: displayStyle(24)),
            if (kTermsAreProvisional) ...[
              const SizedBox(height: 12),
              Text(t.termsProvisional, style: TextStyle(fontSize: 12.5, height: 1.5, color: kDanger)),
            ],
            for (final section in termsSections(isFr ? 'fr' : 'en')) ...[
              const SizedBox(height: 24),
              Text(section.title, style: displayStyle(18)),
              const SizedBox(height: 8),
              Text(section.body, style: TextStyle(fontSize: 13.5, height: 1.6, color: kInkSoft)),
            ],
          ]),
        ),
      ),
    ),
    const Rule(),
    Padding(
      padding: const EdgeInsets.all(16),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(style: ghostButtonStyle(), onPressed: _decline, child: Text(t.declineLabel.toUpperCase())),
        const SizedBox(width: 8),
        FilledButton(style: solidButtonStyle(), onPressed: widget.onAccept, child: Text(t.acceptLabel.toUpperCase())),
      ]),
    ),
  ]);

  Widget _declinedBody(AppLocalizations t) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(t.termsDeclined, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.6, color: kInkSoft)),
      const SizedBox(height: 20),
      OutlinedButton(
        style: hoverFillStyle(),
        onPressed: () => setState(() => declined = false),
        child: Text(t.termsReadAgain.toUpperCase()),
      ),
    ]),
  );
}