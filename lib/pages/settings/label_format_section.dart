import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/components/labels/label_format.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Web LabelFormatEditor: a preset in one tap, the margin and gutter to the
/// millimetre when the sheets bought don't line up, and the A4 page drawn to
/// scale. kovo also takes the number of columns and rows.
class LabelFormatSection extends StatefulWidget {
  const LabelFormatSection({super.key});
  @override
  State<LabelFormatSection> createState() => _LabelFormatSectionState();
}

class _LabelFormatSectionState extends State<LabelFormatSection> {
  LabelFormat? format;
  Object? loadError;
  String? message;
  bool isError = false;

  final margin = TextEditingController();
  final gutter = TextEditingController();
  final columns = TextEditingController();
  final rows = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [margin, gutter, columns, rows]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final loaded = await ApiService.getLabelFormat();
      if (mounted) setState(() => _fill(loaded));
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  static String _number(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  void _fill(LabelFormat value) {
    format = value;
    margin.text = _number(value.marginMm);
    gutter.text = _number(value.gutterMm);
    columns.text = '${value.columns}';
    rows.text = '${value.rows}';
    loadError = null;
  }

  Future<void> _apply(LabelFormat next) async {
    final t = AppLocalizations.of(context)!;
    final before = format!;
    // Out of bounds comes back inside them, a preset gets its name again.
    var wanted = LabelFormat.fromJson(next.toJson());
    final preset = LabelFormat.presets.where((p) =>
        p.columns == wanted.columns && p.rows == wanted.rows && p.marginMm == wanted.marginMm && p.gutterMm == wanted.gutterMm);
    wanted = wanted.copyWith(presetId: preset.firstOrNull?.presetId ?? 'custom');
    setState(() {
      _fill(wanted);
      message = null;
    });
    if (wanted == before) return;
    try {
      await ApiService.updateSettings({'label_format': wanted.toJson()});
      if (mounted) {
        setState(() {
          message = t.formatSaved;
          isError = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fill(before);
        message = t.apiError(e);
        isError = true;
      });
    }
  }

  void _typed() {
    double number(TextEditingController c, double fallback) => double.tryParse(c.text.replaceAll(',', '.')) ?? fallback;
    final current = format!;
    _apply(current.copyWith(
      marginMm: number(margin, current.marginMm),
      gutterMm: number(gutter, current.gutterMm),
      columns: int.tryParse(columns.text) ?? current.columns,
      rows: int.tryParse(rows.text) ?? current.rows,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final current = format;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.labelFormatSection),
      const SizedBox(height: 12),
      if (current == null)
        loadError == null
            ? Padding(padding: const EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: kInk)))
            : FormMessage(t.apiError(loadError!), isError: true)
      else
        WebCard(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(builder: (context, constraints) {
            final controls = _controls(t, current);
            final preview = _Sheet(format: current);
            if (constraints.maxWidth >= 560) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: controls),
                const SizedBox(width: 16),
                preview,
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [controls, const SizedBox(height: 16), Center(child: preview)]);
          }),
        ),
    ]);
  }

  Widget _controls(AppLocalizations t, LabelFormat current) {
    final decimal = NumberFormat('0.#', t.localeName);
    final details = {
      'a4-4': (t.preset4, t.preset4Hint(decimal.format(LabelFormat.presets[0].qrMm.roundToDouble()))),
      'a4-6': (t.preset6, t.preset6Hint),
      'a4-8': (t.preset8, t.preset8Hint),
      'a4-2': (t.preset2, t.preset2Hint),
    };
    Widget field(String label, TextEditingController controller, {String? suffix, bool decimals = false}) => LabeledField(
      label: label,
      child: Focus(
        // Saved when the field is left, or with Enter.
        onFocusChange: (focused) {
          if (!focused) _typed();
        },
        child: TextField(
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: decimals),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimals ? '[0-9.,]' : '[0-9]')), LengthLimitingTextInputFormatter(4)],
          onSubmitted: (_) => _typed(),
          style: const TextStyle(fontSize: 14.4),
          decoration: InputDecoration(helperText: suffix),
        ),
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldGrid(minWidth: 170, spacing: 8, children: [
        for (final preset in LabelFormat.presets)
          Semantics(
            button: true,
            selected: current.presetId == preset.presetId,
            child: InkWell(
              onTap: () => _apply(preset),
              child: Container(
                constraints: const BoxConstraints(minHeight: 82),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: current.presetId == preset.presetId ? kSurface : null,
                  border: Border.all(color: current.presetId == preset.presetId ? kInk : kLine),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(details[preset.presetId]!.$1, style: const TextStyle(fontSize: 13.8)),
                  const SizedBox(height: 4),
                  Text(details[preset.presetId]!.$2, style: TextStyle(fontSize: 11.2, height: 1.35, color: kMuted)),
                ]),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 16),
      FieldGrid(minWidth: 110, children: [
        field(t.pageMargin, margin, suffix: 'mm', decimals: true),
        field(t.gutter, gutter, suffix: 'mm', decimals: true),
        field(t.columnsLabel, columns, suffix: '1–4'),
        field(t.rowsLabel, rows, suffix: '1–8'),
      ]),
      const SizedBox(height: 16),
      MetricBand(columns: 3, valueSize: 13.4, cells: [
        (label: t.labelSize, value: '${decimal.format(current.labelWidthMm)} × ${decimal.format(current.labelHeightMm)} mm', danger: false),
        (label: t.qrSize, value: '${decimal.format(current.qrMm)} mm', danger: false),
        (label: t.perPageLabel, value: '${current.perPage}', danger: false),
      ]),
      if (message != null) ...[const SizedBox(height: 12), FormMessage(message!, isError: isError)],
    ]);
  }
}

/// The A4 page to scale.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.format});
  final LabelFormat format;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    const width = 144.0;
    const mm = width / LabelFormat.pageWidthMm;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: width,
        height: LabelFormat.pageHeightMm * mm,
        decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
        child: Stack(children: [
          for (var i = 0; i < format.perPage; i++)
            Positioned(
              left: (format.marginMm + (i % format.columns) * (format.labelWidthMm + format.gutterMm)) * mm,
              top: (format.marginMm + (i ~/ format.columns) * (format.labelHeightMm + format.gutterMm)) * mm,
              width: format.labelWidthMm * mm,
              height: format.labelHeightMm * mm,
              child: DecoratedBox(decoration: BoxDecoration(color: kSurface, border: Border.all(color: kLineStrong))),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Text(t.sheetCaption(format.perPage).toUpperCase(), style: TextStyle(fontSize: 9.6, letterSpacing: 1.6, color: kMuted)),
    ]);
  }
}