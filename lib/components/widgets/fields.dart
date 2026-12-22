import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// A labelled form field (web `.field-label` over the input).
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [FieldLabel(label), child]);
}

/// Fields side by side, [columns] at most, each at least [minWidth] wide.
class FieldGrid extends StatelessWidget {
  const FieldGrid({super.key, required this.children, this.columns = 2, this.minWidth = 160, this.spacing = 16});
  final List<Widget> children;
  final int columns;
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    var count = columns;
    while (count > 1 && (constraints.maxWidth - spacing * (count - 1)) / count < minWidth) {
      count--;
    }
    final width = (constraints.maxWidth - spacing * (count - 1)) / count;
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [for (final child in children) SizedBox(width: width, child: child)],
    );
  });
}

/// A whole number typed by hand.
class IntField extends StatelessWidget {
  const IntField({super.key, required this.controller, this.onChanged, this.enabled = true, this.hint, this.textAlign = TextAlign.start});
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final String? hint;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    enabled: enabled,
    textAlign: textAlign,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
    style: const TextStyle(fontSize: 14.4),
    decoration: InputDecoration(hintText: hint),
  );
}

/// The web's date input: the date as "11-12-2026" and a calendar button.
/// [today] is the restaurant's date, where the calendar opens when empty.
class DateField extends StatelessWidget {
  const DateField({
    super.key, required this.value, required this.onChanged, required this.today,
    this.firstDate, this.lastDate, this.clearable = false, this.enabled = true,
  });
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime today;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool clearable;
  final bool enabled;

  Future<void> _pick(BuildContext context) async {
    final first = firstDate ?? DateTime(2000);
    final last = lastDate ?? DateTime(today.year + 20);
    var initial = value ?? today;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last, currentDate: today);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final date = value;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: enabled ? () => _pick(context) : null,
        child: InputDecorator(
          decoration: InputDecoration(
            enabled: enabled,
            suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
              if (clearable && date != null && enabled)
                InkWell(
                  onTap: () => onChanged(null),
                  child: Tooltip(message: t.clearDate, child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close, size: 14, color: kMuted))),
                ),
              Padding(padding: const EdgeInsets.only(left: 4, right: 12), child: Icon(Icons.calendar_today_outlined, size: 14, color: kInk)),
            ]),
            suffixIconConstraints: const BoxConstraints(minHeight: 20),
          ),
          child: Text(
            date == null ? t.dateHint : DateFormat('dd-MM-yyyy').format(date),
            maxLines: 1,
            style: TextStyle(fontSize: 14.4, color: date == null ? kMuted : kInk, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ),
    );
  }
}