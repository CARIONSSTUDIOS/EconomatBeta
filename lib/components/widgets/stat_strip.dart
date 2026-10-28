import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Strip of cells separated by lines, wrapped into [columns] columns.
/// Pads the last row with empty cells if necessary (like the
/// empty gray box for "Active rules" in the mockup).
class StatStrip extends StatelessWidget {
  const StatStrip ({
    super.key,
    required this.cells,
    required this.columns,
    this.background,
    this.padding = const EdgeInsets.all(20),
  });

  final List<Widget> cells;
  final int columns;
  /// null = the theme's grey surface (kSurface).
  final Color? background;

  /// Inner padding of each cell.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final rows = <List<Widget>>[];
    for (var i = 0; i < cells.length; i += columns) {
      final end = (i + columns > cells.length) ? cells.length : i + columns;
      rows.add(cells.sublist(i, end));
    }

    return Container(
      decoration: BoxDecoration(color: background ?? kSurface, border: Border.all(color: kLine)),
      child: Column(children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) Container(height: 1, color: kLine,),
          IntrinsicHeight(
            child: Row(children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) Container(width: 1, color: kLine,),
                Expanded(
                  child: i < rows[r].length
                      ? Padding(padding: padding, child: rows[r][i],)
                      : const SizedBox(),
                )
              ],
            ],),
          ),
        ],
      ],),
    );
  }
}