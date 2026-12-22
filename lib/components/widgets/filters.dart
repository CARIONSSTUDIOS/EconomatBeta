import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// One choice of [FilterChips]. [onDelete] adds a trash icon (an empty
/// category, for who may delete it).
typedef FilterChipItem = ({String label, bool selected, VoidCallback onTap, VoidCallback? onDelete});

/// Web category filter: a row of bordered chips, the chosen one filled. The
/// text keeps its own case (the web's chip buttons aren't uppercased).
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.items, this.deleteTooltip});
  final List<FilterChipItem> items;
  final String? deleteTooltip;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final item in items)
        Container(
          decoration: BoxDecoration(
            color: item.selected ? kInk : Colors.transparent,
            border: Border.all(color: item.selected ? kInk : kLineStrong),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            InkWell(
              onTap: item.onTap,
              child: Padding(
                padding: EdgeInsets.fromLTRB(10, 7, item.onDelete == null ? 10 : 4, 7),
                child: Text(
                  item.label,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 1.7, color: item.selected ? kOnInk : kInkSoft),
                ),
              ),
            ),
            if (item.onDelete != null)
              Tooltip(
                message: deleteTooltip ?? '',
                child: InkWell(
                  onTap: item.onDelete,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 7, 7, 7),
                    child: Icon(Icons.delete_outline, size: 13, color: (item.selected ? kOnInk : kInkSoft).withValues(alpha: 0.6)),
                  ),
                ),
              ),
          ]),
        ),
    ],
  );
}

/// Web status filters: small uppercase words, the chosen one underlined.
class UnderlineTabs<T> extends StatelessWidget {
  const UnderlineTabs({super.key, required this.options, required this.value, required this.onChanged, this.spacing = 16});
  final List<({T value, String label})> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double spacing;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: spacing,
    runSpacing: 4,
    children: [
      for (final option in options)
        InkWell(
          onTap: () => onChanged(option.value),
          child: Container(
            padding: const EdgeInsets.only(top: 4, bottom: 3),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: option.value == value ? kInk : Colors.transparent)),
            ),
            child: Text(
              option.label.toUpperCase(),
              style: TextStyle(fontSize: 10.2, letterSpacing: 1.6, color: option.value == value ? kInk : kMuted),
            ),
          ),
        ),
    ],
  );
}

/// The web's search field: an icon and a line under it, no box.
class UnderlineSearch extends StatelessWidget {
  const UnderlineSearch({super.key, required this.controller, required this.hint, this.onChanged, this.onSubmitted});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    textInputAction: TextInputAction.search,
    style: const TextStyle(fontSize: 14),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: Icon(Icons.search, size: 16, color: kMuted),
      prefixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 20),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      border: UnderlineInputBorder(borderSide: BorderSide(color: kLineStrong)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: kLineStrong)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: kInk)),
    ),
  );
}