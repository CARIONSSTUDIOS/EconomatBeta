import 'dart:async';
import 'dart:convert';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/delivery_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/request_key.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/labels/label_format.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/csv.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/qr_label.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/tab_page.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/delivery/delivery_line.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Web DeliveryView: the header band, the lines (each one a lot), the live QR
/// labels, validation, then printing and the day's deliveries.
///
/// kovo decides the codes (asked from the server, replaced if taken), the
/// suppliers (they must exist), and the price hint is only a hint. A delivery
/// saved can't be edited: "Charger" shows it read-only, with its labels.
class DeliveryPage extends StatefulWidget {
  const DeliveryPage({super.key});
  @override
  State<DeliveryPage> createState() => _DeliveryPageState();
}

class _DeliveryPageState extends State<DeliveryPage> with TabPage<DeliveryPage> {
  @override
  AppTab get tab => AppTab.delivery;

  final _scroll = ScrollController();

  List<Supplier> suppliers = const [];
  List<Article> articles = const [];
  List<CategoryRules> categories = const [];
  List<StorageLocation> locations = const [];
  List<DeliveryRecord> recent = const [];
  LabelFormat labelFormat = const LabelFormat();
  Object? loadError;
  bool loaded = false;

  // The form.
  int? supplierId;
  final reference = TextEditingController();
  DateTime? deliveredAt;
  final lines = <DraftLine>[];
  int _nextLine = 1;
  final copies = TextEditingController(text: '1');

  /// Saved (just now, or loaded from the list): shown read-only.
  DeliveryRecord? saved;
  String? savedNotice;
  bool loadedFromList = false;

  bool saving = false;
  String? message;
  bool isError = false;
  String? notice; // under the print buttons

  final _key = RequestKey();

  // The inline "new supplier" form.
  bool addingSupplier = false;
  final supplierName = TextEditingController();
  final supplierContact = TextEditingController();
  String? supplierError;

  bool get readOnly => saved != null;
  DateTime get today => restaurantNotifier.value?.today ?? DateTime.now();
  int get copiesPerLot => (int.tryParse(copies.text) ?? 1).clamp(1, 3);

  @override
  void initState() {
    super.initState();
    _newReceipt();
    reload();
  }

  @override
  void dispose() {
    for (final line in lines) {
      line.dispose();
    }
    _scroll.dispose();
    reference.dispose();
    copies.dispose();
    supplierName.dispose();
    supplierContact.dispose();
    super.dispose();
  }

  @override
  Future<void> reload() async {
    try {
      final results = await Future.wait<Object>([
        ApiService.getSuppliers(),
        ApiService.getArticles(),
        ApiService.getCategories(),
        ApiService.getLocations(),
        ApiService.getLatestDeliveries(6),
        ApiService.getLabelFormat(),
      ]);
      if (!mounted) return;
      setState(() {
        suppliers = results[0] as List<Supplier>;
        articles = results[1] as List<Article>;
        categories = results[2] as List<CategoryRules>;
        locations = results[3] as List<StorageLocation>;
        recent = results[4] as List<DeliveryRecord>;
        labelFormat = results[5] as LabelFormat;
        loaded = true;
        loadError = null;
        if (!readOnly) {
          for (final line in lines) {
            line.categoryId ??= categories.firstOrNull?.id;
          }
        }
      });
    } catch (e) {
      if (mounted && sessionController.value != null) setState(() => loadError = e);
    }
  }

  /// For the line cards.
  void update(VoidCallback change) => setState(change);

  // --------------------------------------------------------------- the form

  void _newReceipt() {
    for (final line in lines) {
      line.dispose();
    }
    lines.clear();
    _nextLine = 1;
    supplierId = null;
    reference.clear();
    deliveredAt = null;
    saved = null;
    savedNotice = null;
    loadedFromList = false;
    message = null;
    notice = null;
    addingSupplier = false;
    copies.text = '1';
    lines.add(DraftLine(_nextLine++, categoryId: categories.firstOrNull?.id));
    unawaited(_freshReference());
  }

  Future<void> _freshReference() async {
    try {
      final codes = await ApiService.deliveryCodes(0);
      if (mounted && !readOnly) setState(() => reference.text = codes.reference);
    } catch (_) {
      // The server makes one at saving if none is sent.
    }
  }

  /// The server's code for a line that now has a product.
  Future<void> _askCode(DraftLine line) async {
    if (line.codeAsked || line.lotCode.text.isNotEmpty || line.name.isEmpty) return;
    line.codeAsked = true;
    try {
      final codes = await ApiService.deliveryCodes(1);
      if (mounted && lines.contains(line) && line.lotCode.text.isEmpty) {
        setState(() => line.lotCode.text = codes.lotCodes.firstOrNull ?? '');
      }
    } catch (_) {
      line.codeAsked = false; // tried again at the next change
    }
  }

  DateTime get _date => deliveredAt ?? today;

  /// The category's automatic expiry, unless the date was typed.
  void _autoExpiry(DraftLine line) {
    if (line.expiryTyped) return;
    final days = line.category(articles, categories)?.autoExpirationDays;
    line.expiry = days == null || line.name.isEmpty ? null : DateTime(_date.year, _date.month, _date.day + days);
  }

  void _productChanged(DraftLine line) {
    setState(() {
      message = null;
      final product = line.existing(articles);
      if (product != null) {
        line.categoryId = product.categoryId;
        line.threshold.text = '${product.minThreshold}';
      } else {
        final category = line.category(articles, categories);
        if (category != null) line.threshold.text = '${category.defaultThreshold}';
      }
      _autoExpiry(line);
      if (line.name.isEmpty) line.priceHint = null;
    });
    _askCode(line);
    _askPrice(line);
  }

  Future<void> _askPrice(DraftLine line) async {
    final product = line.existing(articles);
    final supplier = supplierId;
    final key = product == null || supplier == null ? null : '${product.id}-$supplier';
    if (key == line.hintKey) return;
    line.hintKey = key;
    setState(() => line.priceHint = null);
    if (key == null || sessionController.value?.user.hasAnyPermission(const ['view_prices']) != true) return;
    try {
      final hint = await ApiService.getPriceHint(article: product!.id, supplier: supplier!);
      if (mounted && line.hintKey == key) setState(() => line.priceHint = hint);
    } catch (_) {
      // Only a hint.
    }
  }

  void _supplierChanged(int id) {
    setState(() {
      supplierId = id;
      message = null;
    });
    for (final line in lines) {
      _askPrice(line);
    }
  }

  Future<void> _createSupplier() async {
    final t = AppLocalizations.of(context)!;
    setState(() => supplierError = null);
    try {
      final created = await ApiService.saveSupplier(payload: Supplier.payload(
        name: supplierName.text, contact: supplierContact.text, email: '', phone: '',
      ));
      if (!mounted) return;
      setState(() {
        suppliers = [...suppliers, created]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        addingSupplier = false;
      });
      _supplierChanged(created.id);
      notifyDataChanged();
    } catch (e) {
      if (mounted) setState(() => supplierError = t.apiError(e));
    }
  }

  List<DraftLine> get _complete => lines.where((l) => l.complete).toList();

  /// What is missing before saving, or null.
  String? _missing(AppLocalizations t) {
    if (supplierId == null) return t.hintSupplier;
    if (reference.text.trim().isEmpty) return t.hintReference;
    final started = lines.where((l) => l.name.isNotEmpty);
    if (started.isEmpty || started.any((l) => !l.complete)) return t.hintLine;
    return null;
  }

  Map<String, dynamic> _body() => {
    'supplier': supplierId,
    'delivered_at': civilDate(_date),
    'reference': reference.text.trim().toUpperCase(),
    'lines': [
      for (final line in _complete)
        {
          if (line.existing(articles) != null)
            'article': line.existing(articles)!.id
          else
            'new_product': {
              'name': line.name,
              'category': line.categoryId,
              'threshold': ?int.tryParse(line.threshold.text),
              'storage_location': ?line.locationId,
            },
          'quantity': line.quantityValue,
          'unit_price': ?_priceText(line),
          'expiry_date': ?(line.expiry == null ? null : civilDate(line.expiry!)),
          'lot_code': ?(line.lotCode.text.trim().isEmpty ? null : line.lotCode.text.trim().toUpperCase()),
        },
    ],
  };

  static String? _priceText(DraftLine line) {
    final text = line.price.text.trim().replaceAll(',', '.').replaceAll(' ', '');
    return text.isEmpty ? null : text;
  }

  Future<void> _validate() async {
    final t = AppLocalizations.of(context)!;
    final body = _body();
    final sent = _complete;
    setState(() {
      saving = true;
      message = null;
      notice = null;
    });
    try {
      final result = await ApiService.saveDelivery(body, key: _key.forSignature(jsonEncode(body)));
      _key.done();
      if (!mounted) return;
      setState(() {
        _show(result.delivery);
        savedNotice = [
          t.lotsCreated(result.delivery.lots.length),
          if (result.reference != null) t.referenceReplaced(result.reference!.requested, result.reference!.assigned),
          for (final code in result.lotCodes) t.lotCodeReplaced(code.requested, code.assigned),
        ].join('\n');
      });
      notifyDataChanged();
    } catch (e) {
      if (!mounted) return;
      var text = t.apiError(e);
      // Which line the server refused.
      final line = e is ApiException ? e.extra['line'] : null;
      if (line is int && line >= 1 && line <= sent.length) text = t.atLine(text, '${sent[line - 1].number}'.padLeft(2, '0'));
      setState(() {
        message = text;
        isError = true;
      });
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  /// Fills the form with a saved delivery, read-only.
  void _show(DeliveryRecord delivery) {
    for (final line in lines) {
      line.dispose();
    }
    lines.clear();
    _nextLine = 1;
    for (final lot in delivery.lots) {
      final article = articles.where((a) => a.id == lot.articleId).firstOrNull;
      final line = DraftLine(_nextLine++, categoryId: article?.categoryId);
      line.product.text = lot.articleName;
      line.quantity.text = '${lot.initialQuantity}';
      final price = double.tryParse(lot.purchasePrice ?? '');
      if (price != null && price > 0) line.price.text = _amount(price);
      if (article != null) line.threshold.text = '${article.minThreshold}';
      line.lotCode.text = lot.code;
      line.expiry = lot.expiryDate;
      lines.add(line);
    }
    saved = delivery;
    supplierId = delivery.supplierId;
    reference.text = delivery.reference;
    deliveredAt = delivery.deliveredAt;
    message = null;
    notice = null;
    addingSupplier = false;
  }

  void _load(DeliveryRecord delivery) {
    setState(() {
      _show(delivery);
      loadedFromList = true;
      savedNotice = null;
    });
    // The list is at the bottom of the page: back up to what was loaded.
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  // ------------------------------------------------------- labels and files

  String _categoryLabel(DraftLine line) {
    final category = line.category(articles, categories);
    if (category == null) return '';
    return category.mode == 'fefo' ? '${category.name} · FEFO' : category.name;
  }

  /// One label per lot (the live preview before saving).
  LabelData _label(DraftLine line) {
    final lot = saved?.lots.where((l) => l.code == line.lotCode.text).firstOrNull;
    final code = line.lotCode.text.trim().toUpperCase();
    final restaurant = restaurantNotifier.value;
    final category = _categoryLabel(line);
    return LabelData(
      restaurant: restaurant?.name ?? '',
      productName: line.name,
      categoryLabel: category.isEmpty ? null : category,
      lotCode: code,
      quantity: line.quantity.text,
      expiry: line.expiry,
      receivedAt: lot?.receivedAt ?? _date,
      qrValue: lot?.qr ?? 'kovo://${restaurant?.slug ?? ''}/lot/${code.isEmpty ? 'PREVIEW' : code}',
    );
  }

  List<DraftLine> get _printable => lines.where((l) => l.name.isNotEmpty && l.lotCode.text.isNotEmpty).toList();

  List<LabelData> get _labels => [
    for (final line in _printable)
      for (var i = 0; i < copiesPerLot; i++) _label(line).numbered(i, copiesPerLot),
  ];

  Future<void> _print() async {
    final t = AppLocalizations.of(context)!;
    try {
      await printLabels(_labels, labelFormat, t, name: reference.text);
    } catch (_) {
      if (mounted) setState(() => notice = t.printFailed);
    }
  }

  Future<void> _export() async {
    final t = AppLocalizations.of(context)!;
    final delivery = saved;
    if (delivery == null) return;
    final french = t.localeName == 'fr';
    final rows = <List<Object?>>[
      french
          ? ['reference', 'fournisseur', 'date_livraison', 'produit', 'lot', 'quantite', 'unite', 'expiration', 'qr', 'copie', 'copies_total']
          : ['reference', 'supplier', 'delivery_date', 'product', 'batch', 'quantity', 'unit', 'expiration', 'qr', 'copy', 'total_copies'],
      for (final lot in delivery.lots)
        for (var i = 1; i <= copiesPerLot; i++)
          [
            delivery.reference,
            delivery.supplierName,
            delivery.deliveredAt == null ? '' : civilDate(delivery.deliveredAt!),
            lot.articleName,
            lot.code,
            lot.initialQuantity,
            articles.where((a) => a.id == lot.articleId).firstOrNull?.unit ?? '',
            lot.expiryDate == null ? '' : civilDate(lot.expiryDate!),
            lot.qr,
            i,
            copiesPerLot,
          ],
    ];
    final name = delivery.reference.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]+'), '-');
    try {
      final done = await saveCsv('${restaurantNotifier.value?.slug ?? 'kovo'}-qr-$name.csv', rows);
      if (mounted && done) setState(() => notice = t.csvSaved);
    } catch (_) {
      if (mounted) setState(() => notice = t.csvFailed);
    }
  }

  String _amount(num value) {
    final currency = restaurantNotifier.value?.currency ?? const Currency();
    return value.toStringAsFixed(value == value.roundToDouble() ? 0 : currency.decimals);
  }

  // ------------------------------------------------------------------ view

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final supplier = suppliers.where((s) => s.id == supplierId).firstOrNull;
    final supplierText = supplier?.name ?? saved?.supplierName ?? '—';

    return PageBody(onRefresh: reload, controller: _scroll, children: [
      PageHeader(
        eyebrow: t.deliveryEyebrow,
        title: t.navDelivery,
        trailing: OutlinedButton(
          style: hoverFillStyle(),
          onPressed: () => setState(_newReceipt),
          child: Text(t.newReceipt.toUpperCase()),
        ),
      ),
      if (loadError != null) ...[const SizedBox(height: 16), FormMessage(t.apiError(loadError!), isError: true)],
      if (loadedFromList && saved != null) ...[
        const SizedBox(height: 16),
        FormMessage(t.readOnlyDelivery(saved!.deliveredAt == null ? '—' : formatDay(context, saved!.deliveredAt!))),
      ],
      const SizedBox(height: 40),
      Eyebrow(t.deliveryEyebrow),
      const SizedBox(height: 12),
      const Rule(),
      const SizedBox(height: 20),
      LayoutBuilder(builder: (context, constraints) => FieldGrid(
        columns: constraints.maxWidth >= 700 ? 3 : 1,
        minWidth: 200,
        spacing: 20,
        children: [_supplierField(t), _referenceField(t), _dateField(t)],
      )),
      const SizedBox(height: 40),
      MetricBand(valueSize: 16.8, cells: [
        (label: t.lotsShort, value: '${_complete.length}', danger: false),
        (label: 'QR', value: '${_printable.length * copiesPerLot}', danger: false),
        (label: t.supplierLabel, value: supplierText, danger: false),
        (label: t.dateShort, value: formatDay(context, _date), danger: false),
      ]),
      const SizedBox(height: 40),
      TwoColumns(ratio: 0.592, left: _linesColumn(t), right: _labelsColumn(t)),
      if (recent.isNotEmpty) ...[
        const SizedBox(height: 40),
        Eyebrow(t.todaysDeliveries),
        const SizedBox(height: 12),
        const Rule(),
        const SizedBox(height: 4),
        for (var i = 0; i < recent.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(border: i == recent.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(recent[i].supplierName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
                  Text(
                    '${recent[i].reference} · ${t.lotsCountLabel(recent[i].lots.length)} · '
                    '${recent[i].deliveredAt == null ? '—' : formatDay(context, recent[i].deliveredAt!)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: kMuted),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              TextButton(style: ghostButtonStyle(), onPressed: () => _load(recent[i]), child: Text(t.loadDelivery.toUpperCase())),
            ]),
          ),
      ],
    ]);
  }

  Widget _supplierField(AppLocalizations t) {
    final active = suppliers.where((s) => s.isActive).toList();
    Widget field;
    if (readOnly) {
      field = InputDecorator(
        decoration: const InputDecoration(enabled: false),
        child: Text(saved!.supplierName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.4)),
      );
    } else if (addingSupplier) {
      field = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: supplierName,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14.4),
          decoration: InputDecoration(hintText: t.supplierName),
        ),
        const SizedBox(height: 8),
        TextField(controller: supplierContact, style: const TextStyle(fontSize: 14.4), decoration: InputDecoration(hintText: t.contact)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ElevatedButton(
            style: solidButtonStyle(),
            onPressed: supplierName.text.trim().isEmpty ? null : _createSupplier,
            child: Text(t.create.toUpperCase()),
          ),
          TextButton(style: ghostButtonStyle(), onPressed: () => setState(() => addingSupplier = false), child: Text(t.cancel.toUpperCase())),
        ]),
        if (supplierError != null) ...[const SizedBox(height: 8), FormMessage(supplierError!, isError: true)],
      ]);
    } else {
      field = Row(children: [
        Expanded(
          child: MenuSelect<int>(
            value: supplierId,
            placeholder: t.chooseSupplier,
            options: [for (final s in active) (value: s.id, label: s.name)],
            onChanged: _supplierChanged,
          ),
        ),
        const SizedBox(width: 8),
        SquareIconButton(
          icon: Icons.add,
          iconSize: 16,
          tooltip: t.newSupplier,
          onTap: () => setState(() {
            supplierName.clear();
            supplierContact.clear();
            supplierError = null;
            addingSupplier = true;
          }),
        ),
      ]);
    }
    return LabeledField(label: t.supplierLabel, child: field);
  }

  Widget _referenceField(AppLocalizations t) => LabeledField(
    label: t.referenceLabel,
    child: Row(children: [
      Expanded(
        child: TextField(
          controller: reference,
          enabled: !readOnly,
          onChanged: (_) => setState(() {}),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')), LengthLimitingTextInputFormatter(40)],
          style: const TextStyle(fontSize: 14.4, fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ),
      if (!readOnly) ...[
        const SizedBox(width: 8),
        SquareIconButton(icon: Icons.sync, iconSize: 16, tooltip: t.regenerateReference, onTap: _freshReference),
      ],
    ]),
  );

  Widget _dateField(AppLocalizations t) => LabeledField(
    label: t.deliveryDate,
    child: DateField(
      value: _date,
      today: today,
      lastDate: today,
      enabled: !readOnly,
      onChanged: (value) => setState(() {
        deliveredAt = value;
        for (final line in lines) {
          _autoExpiry(line);
        }
      }),
    ),
  );

  Widget _linesColumn(AppLocalizations t) {
    final missing = _missing(t);
    final canPrint = readOnly && _printable.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.linesTitle),
      const SizedBox(height: 12),
      const Rule(),
      const SizedBox(height: 20),
      for (final line in lines) ...[
        _LineCard(
          key: ObjectKey(line),
          line: line,
          state: this,
        ),
        const SizedBox(height: 16),
      ],
      if (!readOnly)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: () => setState(() => lines.add(DraftLine(_nextLine++, categoryId: categories.firstOrNull?.id))),
            icon: const Icon(Icons.add, size: 14),
            label: Text(t.addLine.toUpperCase()),
          ),
        ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              style: hoverFillStyle(),
              onPressed: canPrint ? _print : null,
              icon: const Icon(Icons.print_outlined, size: 14),
              label: Text(t.printQrCount(_printable.length * copiesPerLot).toUpperCase()),
            ),
            OutlinedButton.icon(
              style: hoverFillStyle(),
              onPressed: canPrint ? _export : null,
              icon: const Icon(Icons.download_outlined, size: 14),
              label: Text(t.exportCsv.toUpperCase()),
            ),
          ]),
          ElevatedButton.icon(
            style: solidButtonStyle(),
            onPressed: readOnly || saving || missing != null ? null : _validate,
            icon: const Icon(Icons.check, size: 14),
            label: Text((saving ? t.validating : readOnly ? t.deliveryValidated : t.validateDelivery).toUpperCase()),
          ),
        ],
      ),
      if (!readOnly && missing != null && message == null) ...[
        const SizedBox(height: 12),
        Text(missing, style: TextStyle(fontSize: 12.5, color: kMuted)),
      ],
      if (message != null) ...[const SizedBox(height: 16), FormMessage(message!, isError: isError)],
      if (notice != null) ...[const SizedBox(height: 12), FormMessage(notice!)],
      if (readOnly) ...[
        const SizedBox(height: 16),
        WebCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (savedNotice != null) ...[Text(savedNotice!, style: const TextStyle(fontSize: 13.6, height: 1.5)), const SizedBox(height: 12)],
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(style: hoverFillStyle(), onPressed: canPrint ? _print : null, child: Text(t.printQr.toUpperCase())),
              OutlinedButton(
                style: hoverFillStyle(),
                onPressed: _printable.isEmpty ? null : () => openTab(AppTab.scan, lotCode: _printable.first.lotCode.text),
                child: Text(t.scanFirstLot.toUpperCase()),
              ),
              TextButton(style: ghostButtonStyle(), onPressed: () => setState(_newReceipt), child: Text(t.newReceipt.toUpperCase())),
            ]),
          ]),
        ),
      ],
    ]);
  }

  Widget _labelsColumn(AppLocalizations t) {
    final printable = _printable;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Eyebrow(t.qrLabelsTitle)),
        Eyebrow(t.lotsCountLabel(printable.length)),
      ]),
      const SizedBox(height: 12),
      const Rule(),
      const SizedBox(height: 20),
      WebCard(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.copiesPerLot.toUpperCase(), style: labelStyle(size: 9.6).copyWith(fontWeight: FontWeight.w400)),
              const SizedBox(height: 4),
              Text(t.copiesHint, style: TextStyle(fontSize: 11.5, height: 1.5, color: kMuted)),
            ]),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 76,
            child: TextField(
              controller: copies,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[1-3]')), LengthLimitingTextInputFormatter(1)],
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14.4),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      // Two labels side by side where there's room, like the print sheet.
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 2 : 1;
        final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final line in printable)
            for (var i = 0; i < copiesPerLot; i++)
              SizedBox(
                width: width,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: QrLabel(
                    data: _label(line).numbered(i, copiesPerLot),
                    scannable: readOnly,
                    onScan: () => openTab(AppTab.scan, lotCode: line.lotCode.text),
                  ),
                ),
              ),
        ]);
      }),
    ]);
  }
}

/// One line of the form (web: a card per lot).
class _LineCard extends StatelessWidget {
  const _LineCard({super.key, required this.line, required this.state});
  final DraftLine line;
  final _DeliveryPageState state;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final articles = state.articles;
    final product = line.existing(articles);
    final isNew = line.name.isNotEmpty && product == null && !state.readOnly;
    final category = line.category(articles, state.categories);
    final readOnly = state.readOnly;
    final total = line.quantityValue * (line.unitPrice ?? 0);
    final hint = line.priceHint;
    final hintValue = double.tryParse(hint ?? '');
    final showHint = !readOnly && hintValue != null && line.unitPrice != hintValue;
    final currency = restaurantNotifier.value?.currency ?? const Currency();
    const inputStyle = TextStyle(fontSize: 14.4);
    final number = '${line.number}'.padLeft(2, '0');

    void refresh() => state.update(() => state.message = null);

    return WebCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: t.lotNumber(number), style: numericStyle(14, color: kMuted)),
              if (isNew) TextSpan(text: '  · ${t.newProductTag.toUpperCase()}', style: TextStyle(fontSize: 9.6, letterSpacing: 1.6, color: kInk)),
            ])),
          ),
          if (!readOnly)
            Semantics(
              button: true,
              label: t.removeLine,
              child: InkWell(
                onTap: () => state.update(() {
                  state.lines.remove(line);
                  // After the frame: the fields still hold the controllers.
                  WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
                }),
                child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.delete_outline, size: 15, color: kMuted)),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        LabeledField(
          label: t.productFieldLabel,
          child: MenuCombo(
            controller: line.product,
            enabled: !readOnly,
            hint: t.chooseOrType,
            emptyLabel: t.noVisibleProduct,
            options: [for (final a in articles) a.name],
            onChanged: (_) => state._productChanged(line),
          ),
        ),
        const SizedBox(height: 16),
        FieldGrid(minWidth: 130, children: [
          LabeledField(label: t.quantityShort, child: IntField(controller: line.quantity, enabled: !readOnly, onChanged: (_) => refresh())),
          LabeledField(
            label: t.unitPrice,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: line.price,
                enabled: !readOnly,
                keyboardType: TextInputType.numberWithOptions(decimal: currency.decimals > 0),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(currency.decimals > 0 ? '[0-9.,]' : '[0-9]')),
                  LengthLimitingTextInputFormatter(12),
                ],
                onChanged: (_) => refresh(),
                style: inputStyle,
              ),
              // kovo: a hint the user accepts, never filled in by itself.
              if (showHint)
                InkWell(
                  onTap: () => state.update(() => line.price.text = state._amount(hintValue)),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(t.lastPriceHint(currency.format(hint, t.localeName)), style: TextStyle(fontSize: 11, color: kMuted)),
                  ),
                ),
            ]),
          ),
          LabeledField(
            label: t.categoryLabel,
            child: MenuSelect<int>(
              // An existing product keeps its own category.
              enabled: !readOnly && product == null,
              value: category?.id,
              options: [for (final c in state.categories) (value: c.id, label: c.name)],
              onChanged: (id) {
                state.update(() {
                  line.categoryId = id;
                  final chosen = state.categories.where((c) => c.id == id).firstOrNull;
                  if (chosen != null) line.threshold.text = '${chosen.defaultThreshold}';
                  state._autoExpiry(line);
                });
              },
            ),
          ),
          LabeledField(label: t.thresholdShort, child: IntField(controller: line.threshold, enabled: !readOnly && product == null)),
          LabeledField(
            label: t.generatedLot,
            child: TextField(
              controller: line.lotCode,
              enabled: !readOnly,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')), LengthLimitingTextInputFormatter(40)],
              onChanged: (_) => refresh(),
              style: const TextStyle(fontSize: 14.4, fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
          LabeledField(
            label: t.expiryLabel,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DateField(
                value: line.expiry,
                today: state._date,
                firstDate: readOnly ? null : state._date,
                clearable: true,
                enabled: !readOnly,
                onChanged: (value) => state.update(() {
                  line.expiry = value;
                  line.expiryTyped = value != null;
                  state.message = null;
                }),
              ),
              if (!readOnly && line.expiry == null && category?.mode == 'fefo')
                Padding(padding: const EdgeInsets.only(top: 4), child: Text(t.expiryRequiredHint, style: TextStyle(fontSize: 11, color: kMuted))),
            ]),
          ),
          if (isNew && state.locations.isNotEmpty)
            LabeledField(
              label: t.locationLabel,
              child: MenuSelect<int>(
                value: line.locationId ?? 0,
                options: [(value: 0, label: t.noLocation), for (final l in state.locations) (value: l.id, label: l.name)],
                onChanged: (id) => state.update(() => line.locationId = id == 0 ? null : id),
              ),
            ),
        ]),
        if (total > 0) ...[
          const SizedBox(height: 12),
          const Rule(),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text(t.lineTotal.toUpperCase(), style: TextStyle(fontSize: 9.9, letterSpacing: 1.6, color: kMuted))),
            Text(currency.format(total, t.localeName), style: numericStyle(14)),
          ]),
        ],
      ]),
    );
  }
}