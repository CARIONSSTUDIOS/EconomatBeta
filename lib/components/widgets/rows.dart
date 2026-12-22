import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// A list row with the web's 2 px bar on its left and a line under it.
class BarRow extends StatelessWidget {
  const BarRow({
    super.key, required this.barColor, required this.title, required this.subtitle,
    this.trailing, this.onTap, this.last = false,
  });
  final Color barColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
      child: Row(children: [
        Container(width: 2, height: 36, color: barColor),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.2)),
            const SizedBox(height: 2),
            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kMuted)),
          ]),
        ),
        if (trailing != null) ...[const SizedBox(width: 16), trailing!],
      ]),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// The web's thin progress line under a quantity (2 px).
class QuantityBar extends StatelessWidget {
  const QuantityBar(this.ratio, {super.key});
  final double ratio;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 2,
    child: ColoredBox(
      color: kLine,
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: ratio.clamp(0.04, 1.0),
        child: ColoredBox(color: kInk),
      ),
    ),
  );
}

/// The web's band of figures: small uppercase label, value under it.
class MetricBand extends StatelessWidget {
  const MetricBand({super.key, required this.cells, this.columns, this.valueSize = 15});
  final List<({String label, String value, bool danger})> cells;

  /// null = all on one row from 640 px of width, two per row below.
  final int? columns;
  final double valueSize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final count = columns ?? (constraints.maxWidth >= 640 ? cells.length : 2);
    // Narrow cells: tighter, so a long word isn't cut in two.
    final narrow = constraints.maxWidth / count < 130;
    return StatStrip(
    columns: count,
    padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 16, vertical: 14),
    cells: [
      for (final cell in cells)
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(cell.label.toUpperCase(), style: labelStyle(size: narrow ? 8.6 : 9.6).copyWith(fontWeight: FontWeight.w400, letterSpacing: narrow ? 0.6 : 1.5)),
          const SizedBox(height: 6),
          Text(
            cell.value,
            style: TextStyle(fontSize: valueSize, color: cell.danger ? kDanger : kInk, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ]),
    ],
  );
  });
}