import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/stock/correction_block.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// The product sheet as a page (phones): the name and a close button over it.
class ProductSheetPage extends StatefulWidget {
  const ProductSheetPage({super.key, required this.articleId});
  final int articleId;

  @override
  State<ProductSheetPage> createState() => _ProductSheetPageState();
}

class _ProductSheetPageState extends State<ProductSheetPage> {
  String name = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final route = ModalRoute.of(context);
    void close() {
      if (route != null && route.isCurrent) Navigator.of(context).pop();
    }

    return Scaffold(
      backgroundColor: kPaper,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
            child: Row(children: [
              Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.2))),
              const SizedBox(width: 12),
              SquareIconButton(icon: Icons.close, size: 36, iconSize: 16, tooltip: t.closeLabel, onTap: close),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ProductSheetView(
                    articleId: widget.articleId,
                    onName: (value) => setState(() => name = value),
                    onLeave: close,
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Web ProductDetail: figures, lots, correction and traceability of one
/// product. Loads itself, and again after every change of the data.
class ProductSheetView extends StatefulWidget {
  const ProductSheetView({super.key, required this.articleId, this.onName, this.onLeave});
  final int articleId;

  /// The product's name once known (page header).
  final ValueChanged<String>? onName;

  /// Closes the page the sheet is on (scan of a lot, product deleted).
  final VoidCallback? onLeave;

  @override
  State<ProductSheetView> createState() => _ProductSheetViewState();
}

class _ProductSheetViewState extends State<ProductSheetView> {
  ProductSheet? sheet;
  List<CategoryRules> categories = const [];
  List<MovementItem> movements = const [];
  Object? error;
  bool editing = false;
  int _load = 0;

  @override
  void initState() {
    super.initState();
    dataChangedNotifier.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    dataChangedNotifier.removeListener(_reload);
    super.dispose();
  }

  bool _can(List<String> rights) => sessionController.value?.user.hasAnyPermission(rights) ?? false;

  Future<void> _reload() async {
    final load = ++_load;
    try {
      final results = await Future.wait<Object>([
        ApiService.getProductSheet(widget.articleId),
        ApiService.getCategories(),
        if (_can(const ['view_history']))
          ApiService.getMovements({'article': '${widget.articleId}'}, pageSize: 4).then((page) => page.rows),
      ]);
      if (!mounted || load != _load) return;
      setState(() {
        sheet = results[0] as ProductSheet;
        categories = results[1] as List<CategoryRules>;
        movements = results.length > 2 ? results[2] as List<MovementItem> : const [];
        error = null;
      });
      widget.onName?.call(sheet!.article.name);
    } catch (e) {
      if (!mounted || load != _load || sessionController.value == null) return;
      // Deleted meanwhile (here or on another device).
      if (e is ApiException && e.error == ApiError.notFound) sheet = null;
      setState(() => error = e);
    }
  }

  void _scan(Lot lot) {
    widget.onLeave?.call();
    openTab(AppTab.scan, lotCode: lot.code);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final data = sheet;
    if (data == null) {
      if (error != null) return FormMessage(t.apiError(error!), isError: true);
      return Padding(padding: const EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: kInk)));
    }
    final article = data.article;
    final category = categories.where((c) => c.id == article.categoryId).firstOrNull;
    final canEdit = _can(const ['edit_stock', 'edit_thresholds', 'edit_lots', 'edit_expiration_dates']);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (error != null) ...[FormMessage(t.apiError(error!), isError: true), const SizedBox(height: 12)],
      _Summary(sheet: data, category: category),
      const SizedBox(height: 12),
      WebCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Eyebrow(t.lotsTitle)),
            if (canEdit)
              OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: () => setState(() => editing = !editing),
                icon: const Icon(Icons.tune, size: 14),
                label: Text((editing ? t.closeAction : t.editAction).toUpperCase()),
              ),
          ]),
          const SizedBox(height: 12),
          if (data.lots.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(t.noOpenLot, style: TextStyle(fontSize: 14, color: kMuted)))
          else
            for (var i = 0; i < data.lots.length; i++)
              _LotRow(lot: data.lots[i], unit: article.unit, last: i == data.lots.length - 1, onScan: () => _scan(data.lots[i])),
        ]),
      ),
      if (editing && canEdit) ...[
        const SizedBox(height: 12),
        CorrectionBlock(sheet: data, categories: categories, onProductDeleted: () => widget.onLeave?.call()),
      ],
      if (movements.isNotEmpty) ...[
        const SizedBox(height: 12),
        WebCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Eyebrow(t.traceTitle),
            const SizedBox(height: 12),
            for (var i = 0; i < movements.length; i++)
              _TraceRow(movement: movements[i], unit: article.unit, last: i == movements.length - 1),
          ]),
        ),
      ],
    ]);
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.sheet, required this.category});
  final ProductSheet sheet;
  final CategoryRules? category;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final article = sheet.article;
    final rules = category;
    final expired = article.status == 'expired';
    // Portions that can still be served: those of the lots not expired.
    final service = sheet.lots.where((l) => l.status != 'expired').fold(0, (sum, l) => sum + l.quantity);
    final expiry = expired
        ? sheet.lots.map((l) => l.expiryDate).whereType<DateTime>().firstOrNull
        : article.nextExpiry;
    final ratio = article.minThreshold > 0 ? article.quantity / (article.minThreshold * 1.5) : 1.0;

    return WebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (rules != null) ...[Eyebrow('${rules.name} · ${categoryRuleLabel(t, rules)}'), const SizedBox(height: 8)],
              Text(article.name, style: displayStyle(24)),
            ]),
          ),
          const SizedBox(width: 16),
          ProductStatusBadge(article.status),
        ]),
        const SizedBox(height: 24),
        // The threshold goes under the quantity when both don't fit.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: '${article.quantity}', style: numericStyle(48)),
                TextSpan(text: '  ${article.unit}', style: TextStyle(fontSize: 14, color: kMuted)),
              ])),
              Text(t.thresholdValue(article.minThreshold).toUpperCase(), style: TextStyle(fontSize: 11.5, letterSpacing: 1.8, color: kMuted)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        QuantityBar(ratio),
        const SizedBox(height: 24),
        MetricBand(columns: 3, cells: [
          (label: t.statService, value: '$service', danger: false),
          (label: t.statOpenLots, value: '${article.openLots}', danger: false),
          (
            label: expired ? t.statExpiry : t.statNextExpiry,
            value: expiry == null ? '—' : formatDay(context, expiry),
            danger: expired,
          ),
        ]),
      ]),
    );
  }
}

class _LotRow extends StatelessWidget {
  const _LotRow({required this.lot, required this.unit, required this.last, required this.onScan});
  final Lot lot;
  final String unit;
  final bool last;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final expiry = lot.expiryDate;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lot.code, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.8, fontFeatures: [FontFeature.tabularFigures()])),
              Text(
                t.lotLine(lot.quantity, lot.initialQuantity, unit, expiry == null ? '—' : formatDay(context, expiry)),
                style: TextStyle(fontSize: 11.5, color: kMuted),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: LotStatusBadge(lot.status)),
          const SizedBox(width: 8),
          SquareIconButton(icon: Icons.center_focus_weak, size: 36, iconSize: 15, tooltip: t.scanLotAction, onTap: onScan),
        ]),
        const SizedBox(height: 8),
        QuantityBar(lot.quantity / (lot.initialQuantity < 1 ? 1 : lot.initialQuantity)),
      ]),
    );
  }
}

class _TraceRow extends StatelessWidget {
  const _TraceRow({required this.movement, required this.unit, required this.last});
  final MovementItem movement;
  final String unit;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final who = movement.userName.isEmpty ? t.systemUser : movement.userName;
    final lot = movement.lotUnknown ? t.lotUnknown : (movement.lotCode ?? t.lotSection);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(movementTypeLabel(t, movement.type), style: const TextStyle(fontSize: 13.8)),
            Text('$lot · $who · ${formatDayTime(context, movement.createdAt)}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: kMuted)),
          ]),
        ),
        const SizedBox(width: 16),
        Text('${movement.signedQuantity} $unit', style: const TextStyle(fontSize: 12.8, fontFeatures: [FontFeature.tabularFigures()])),
      ]),
    );
  }
}