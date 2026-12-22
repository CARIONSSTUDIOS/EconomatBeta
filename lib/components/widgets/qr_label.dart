import 'package:economat/components/labels/label_format.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Web QrLabel.tsx: the lot label as it prints, drawn at the design's size
/// (346 × 494 px = 91.7 × 130.6 mm) and shrunk to the room it gets. The
/// product's name and the expiry date dominate: they decide at the shelf.
class QrLabel extends StatelessWidget {
  const QrLabel({super.key, required this.data, this.scannable = false, this.onScan});
  final LabelData data;

  /// false before the delivery is validated: the button says "À valider".
  final bool scannable;
  final VoidCallback? onScan;

  static const width = 346.0;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: width),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      // A printed label keeps its size whatever the screen's text setting.
      child: MediaQuery.withNoTextScaling(child: SizedBox(width: width, child: _card(context))),
    ),
  );

  Widget _card(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = t.localeName;
    String day(DateTime? d) => d == null ? '—' : DateFormat('dd MMM yyyy', locale).format(d);
    TextStyle caps(double size, double spacing, {Color? color}) =>
        TextStyle(fontSize: size, fontWeight: FontWeight.w600, letterSpacing: size * spacing, color: color ?? kMuted, height: 1.2);
    const tabular = [FontFeature.tabularFigures()];
    final category = data.categoryLabel;

    return Container(
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(data.restaurant.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: caps(9, 0.22))),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (category != null)
              Container(
                constraints: const BoxConstraints(maxWidth: 170),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(border: Border.all(color: kLineStrong)),
                child: Text(category.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: caps(8.5, 0.12, color: kInk)),
              ),
            if (data.copies > 1 && data.copy != null) ...[
              const SizedBox(height: 3),
              Text('${data.copy! + 1}/${data.copies}', style: TextStyle(fontSize: 8.5, letterSpacing: 1.4, color: kMuted)),
            ],
          ]),
        ]),
        const SizedBox(height: 12),
        Container(height: 2, color: kInk),
        const SizedBox(height: 14),
        Text(data.productName.isEmpty ? t.productSection : data.productName,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 42, height: 1.05, fontWeight: FontWeight.w300, letterSpacing: -0.8, color: kInk)),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Expanded(child: Text(t.labelExpiresOn.toUpperCase(), style: caps(9.5, 0.22))),
          Text(day(data.expiry), style: TextStyle(fontSize: 27, height: 1, fontWeight: FontWeight.w500, color: kInk, fontFeatures: tabular)),
        ]),
        const SizedBox(height: 14),
        Container(height: 1, color: kLine),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 176,
            height: 176,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
            // Level Q: still read with a quarter of the pattern damaged.
            child: QrImageView(data: data.qrValue, errorCorrectionLevel: QrErrorCorrectLevel.Q, padding: EdgeInsets.zero),
          ),
        ),
        const SizedBox(height: 14),
        Text(data.lotCode.isEmpty ? '—' : data.lotCode, textAlign: TextAlign.center, maxLines: 1,
            style: TextStyle(fontSize: 17, letterSpacing: 1, fontWeight: FontWeight.w500, color: kInk, fontFeatures: tabular)),
        const SizedBox(height: 14),
        Container(height: 1, color: kLine),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _Figure(label: t.labelPortions, value: data.quantity.isEmpty ? '—' : data.quantity, style: caps(8.5, 0.2))),
            Container(width: 1, color: kLine),
            const SizedBox(width: 14),
            Expanded(child: _Figure(label: t.labelReceivedOn, value: day(data.receivedAt), style: caps(8.5, 0.2))),
          ]),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: scannable
              ? OutlinedButton.icon(
                  style: hoverFillStyle(),
                  onPressed: onScan,
                  icon: const Icon(Icons.center_focus_weak, size: 14),
                  label: Text(t.scanLotAction.toUpperCase()),
                )
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.center_focus_weak, size: 14, color: kFaint),
                  const SizedBox(width: 8),
                  Text(t.labelToValidate.toUpperCase(), style: caps(10.2, 0.16, color: kFaint)),
                ]),
        ),
      ]),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.style});
  final String label;
  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: style),
    const SizedBox(height: 2),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 17, color: kInk, fontFeatures: const [FontFeature.tabularFigures()])),
  ]);
}