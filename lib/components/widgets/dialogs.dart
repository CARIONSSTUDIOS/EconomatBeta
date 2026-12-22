import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// "Are you sure?" before something that can't be undone. [danger] draws the
/// confirm button in the critical colour.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = true,
}) async {
  final t = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.cancel.toUpperCase())),
        OutlinedButton(
          style: danger ? hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger) : hoverFillStyle(),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel.toUpperCase()),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// The web's feedback line under a form: bordered, in the critical colour for
/// an error.
class FormMessage extends StatelessWidget {
  const FormMessage(this.text, {super.key, this.isError = false});
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(border: Border.all(color: isError ? kDanger : kLineStrong)),
      child: Text(text, style: TextStyle(fontSize: 12.8, height: 1.4, color: isError ? kDanger : kInkSoft)),
    ),
  );
}