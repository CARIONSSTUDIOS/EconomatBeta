import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/request_key.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web StockCorrectionPanel, with kovo's rules: each field only with its
/// right, the lot's status is computed (never set), and the product's name,
/// unit, category and location are editable too.
class CorrectionBlock extends StatefulWidget {
  const CorrectionBlock({super.key, required this.sheet, required this.categories, required this.onProductDeleted});
  final ProductSheet sheet;
  final List<CategoryRules> categories;
  final VoidCallback onProductDeleted;

  @override
  State<CorrectionBlock> createState() => _CorrectionBlockState();
}

class _CorrectionBlockState extends State<CorrectionBlock> {
  final threshold = TextEditingController();
  final name = TextEditingController();
  final unit = TextEditingController();
  final quantity = TextEditingController();
  final note = TextEditingController();
  late int categoryId;
  int? locationId;
  List<StorageLocation> locations = const [];

  int? lotId;
  DateTime? expiry;

  bool busy = false;
  String? message;
  bool isError = false;

  final _correctKey = RequestKey();
  final _deleteKey = RequestKey();

  bool _can(List<String> rights) => sessionController.value?.user.hasAnyPermission(rights) ?? false;
  bool get _editsProduct => _can(const ['edit_stock', 'edit_thresholds']);
  bool get _editsQuantity => _can(const ['edit_stock', 'edit_lots']);
  bool get _editsExpiry => _can(const ['edit_expiration_dates', 'edit_lots']);

  Lot? get _lot => widget.sheet.lots.where((l) => l.id == lotId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _fillProduct();
    _selectLot(widget.sheet.lots.firstOrNull);
    if (_editsProduct) _loadLocations();
  }

  @override
  void didUpdateWidget(CorrectionBlock old) {
    super.didUpdateWidget(old);
    final before = old.sheet.article, after = widget.sheet.article;
    if (before.name != after.name || before.unit != after.unit || before.minThreshold != after.minThreshold ||
        before.categoryId != after.categoryId || before.storageLocationId != after.storageLocationId) {
      _fillProduct();
    }
    final was = old.sheet.lots.where((l) => l.id == lotId).firstOrNull;
    final now = _lot;
    if (now == null) {
      _selectLot(widget.sheet.lots.firstOrNull);
    } else if (was == null || was.quantity != now.quantity || was.expiryDate != now.expiryDate) {
      _selectLot(now);
    }
  }

  @override
  void dispose() {
    for (final c in [threshold, name, unit, quantity, note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fillProduct() {
    final article = widget.sheet.article;
    threshold.text = '${article.minThreshold}';
    name.text = article.name;
    unit.text = article.unit;
    categoryId = article.categoryId;
    locationId = article.storageLocationId;
  }

  void _selectLot(Lot? lot) {
    lotId = lot?.id;
    quantity.text = '${lot?.quantity ?? 0}';
    expiry = lot?.expiryDate;
    note.clear();
  }

  Future<void> _loadLocations() async {
    try {
      final list = await ApiService.getLocations();
      if (mounted) setState(() => locations = list);
    } catch (_) {
      // The location can't be changed then; the rest of the form works.
    }
  }

  Map<String, dynamic> _productChanges() {
    final article = widget.sheet.article;
    final wanted = int.tryParse(threshold.text);
    return {
      if (wanted != null && wanted != article.minThreshold) 'min_threshold': wanted,
      if (name.text.trim() != article.name) 'name': name.text.trim(),
      if (unit.text.trim() != article.unit) 'unit': unit.text.trim(),
      if (categoryId != article.categoryId) 'category': categoryId,
      if (locations.isNotEmpty && locationId != article.storageLocationId) 'storage_location': locationId,
    };
  }

  void _say(String text, {bool error = false}) => setState(() {
    message = text;
    isError = error;
  });

  Future<void> _run(Future<void> Function() action) async {
    final t = AppLocalizations.of(context)!;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) _say(t.apiError(e), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context)!;
    final lot = _lot;
    final changes = _editsProduct ? _productChanges() : <String, dynamic>{};
    final newQuantity = lot != null && _editsQuantity ? int.tryParse(quantity.text) : null;
    final quantityChanged = newQuantity != null && newQuantity != lot!.quantity;
    final expiryChanged = lot != null && _editsExpiry && expiry != lot.expiryDate;
    if (changes.isEmpty && !quantityChanged && !expiryChanged) {
      _say(t.noChange, error: true);
      return;
    }
    await _run(() async {
      var saved = false;
      try {
        if (changes.isNotEmpty) {
          await ApiService.updateArticle(widget.sheet.article.id, changes);
          saved = true;
        }
        if (quantityChanged || expiryChanged) {
          final sentQuantity = quantityChanged ? newQuantity : null;
          await ApiService.correctLot(
            lot.id,
            quantity: sentQuantity,
            expiry: expiry,
            changeExpiry: expiryChanged,
            note: note.text,
            key: _correctKey.forSignature(
              '${lot.id} $sentQuantity ${expiryChanged ? expiry : '-'} ${note.text} ${lot.quantity} ${lot.expiryDate}',
            ),
          );
          _correctKey.done();
          saved = true;
        }
      } finally {
        // Even half done, the screens must show what was written.
        if (saved) notifyDataChanged();
      }
      if (!mounted) return;
      note.clear();
      _say(t.correctionSaved);
    });
  }

  Future<void> _deleteLot() async {
    final t = AppLocalizations.of(context)!;
    final lot = _lot;
    if (lot == null) return;
    final confirmed = await confirmDialog(context,
        title: t.deleteLotTitle, message: t.deleteLotMessage(lot.code), confirmLabel: t.genericDelete);
    if (!confirmed || !mounted) return;
    await _run(() async {
      await ApiService.deleteLot(lot.id, key: _deleteKey.forSignature('${lot.id}'));
      _deleteKey.done();
      if (mounted) _say(t.lotDeletedNotice);
      notifyDataChanged();
    });
  }

  Future<void> _deleteProduct() async {
    final t = AppLocalizations.of(context)!;
    final article = widget.sheet.article;
    final confirmed = await confirmDialog(context,
        title: t.deleteProductTitle, message: t.deleteProductMessage(article.name), confirmLabel: t.genericDelete);
    if (!confirmed || !mounted) return;
    await _run(() async {
      await ApiService.deleteArticle(article.id);
      widget.onProductDeleted();
      notifyDataChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lots = widget.sheet.lots;
    final lot = _lot;
    final showLot = lot != null && (_editsQuantity || _editsExpiry || _can(const ['edit_lots']));
    final canDeleteLot = lot != null && _can(const ['edit_lots']);
    final canDeleteProduct = _can(const ['edit_stock']);

    return WebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Eyebrow(t.correctionTitle),
        const SizedBox(height: 16),
        FieldGrid(children: [
          if (_editsProduct) ...[
            LabeledField(label: t.productThreshold, child: IntField(controller: threshold)),
            LabeledField(
              label: t.productName,
              child: TextField(controller: name, maxLength: 100, buildCounter: _noCounter, style: const TextStyle(fontSize: 14.4)),
            ),
            LabeledField(
              label: t.unitLabel,
              child: TextField(controller: unit, maxLength: 20, buildCounter: _noCounter, style: const TextStyle(fontSize: 14.4)),
            ),
            LabeledField(
              label: t.categoryLabel,
              child: MenuSelect<int>(
                value: categoryId,
                options: [for (final c in widget.categories) (value: c.id, label: c.name)],
                onChanged: (v) => setState(() => categoryId = v),
              ),
            ),
            LabeledField(
              label: t.locationLabel,
              child: MenuSelect<int>(
                enabled: locations.isNotEmpty,
                value: locationId ?? 0,
                options: [(value: 0, label: t.noLocation), for (final l in locations) (value: l.id, label: l.name)],
                onChanged: (v) => setState(() => locationId = v == 0 ? null : v),
              ),
            ),
          ],
          if (showLot) ...[
            LabeledField(
              label: t.lotSection,
              child: MenuSelect<int>(
                value: lotId,
                options: [for (final l in lots) (value: l.id, label: l.code)],
                onChanged: (v) => setState(() {
                  _selectLot(lots.firstWhere((l) => l.id == v));
                  message = null;
                }),
              ),
            ),
            if (_editsQuantity) LabeledField(label: t.remainingQuantityLabel, child: IntField(controller: quantity)),
            if (_editsExpiry)
              LabeledField(
                label: t.expiryLabel,
                child: DateField(
                  value: expiry,
                  today: restaurantNotifier.value?.today ?? DateTime.now(),
                  clearable: true,
                  onChanged: (v) => setState(() => expiry = v),
                ),
              ),
            if (_editsQuantity || _editsExpiry)
              LabeledField(
                label: t.noteLabel,
                child: TextField(controller: note, maxLength: 255, buildCounter: _noCounter, style: const TextStyle(fontSize: 14.4)),
              ),
          ],
        ]),
        const SizedBox(height: 20),
        ElevatedButton(
          style: solidButtonStyle(),
          onPressed: busy ? null : _save,
          child: Text(t.saveCorrection.toUpperCase()),
        ),
        if (canDeleteLot || canDeleteProduct) ...[
          const SizedBox(height: 8),
          FieldGrid(spacing: 8, children: [
            if (canDeleteLot)
              OutlinedButton.icon(
                style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
                onPressed: busy ? null : _deleteLot,
                icon: const Icon(Icons.delete_outline, size: 15),
                label: Text(t.deleteLotAction.toUpperCase()),
              ),
            if (canDeleteProduct)
              OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: busy ? null : _deleteProduct,
                icon: const Icon(Icons.delete_outline, size: 15),
                label: Text(t.deleteProductAction.toUpperCase()),
              ),
          ]),
        ],
        if (message != null) ...[const SizedBox(height: 12), FormMessage(message!, isError: isError)],
      ]),
    );
  }

  static Widget? _noCounter(BuildContext context, {required int currentLength, required bool isFocused, int? maxLength}) => null;
}