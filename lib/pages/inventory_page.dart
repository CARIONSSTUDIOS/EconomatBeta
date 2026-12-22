import 'dart:math' as math;

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/purchase_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/tab_page.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Web InventoryView: what was bought over a period, one line per product,
/// with the suppliers' prices when a line is opened. Cards on a phone.
/// kovo computes the period's lots and total (needs `view_prices`), and
/// compares one product's prices for the "Comparer" alert.
class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});
  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> with TabPage<InventoryPage> {
  static const _storageKey = 'inventory_filters';

  @override
  AppTab get tab => AppTab.inventory;

  /// null = the default period (the last 30 restaurant days).
  DateTime? from;
  DateTime? to;
  int? supplierId;
  int? categoryId;

  PurchaseReport? report;
  List<PurchaseRow> rows = const [];
  List<Supplier> suppliers = const [];
  List<CategoryRules> categories = const [];
  Map<int, String> units = const {};
  Object? error;
  int? expanded;

  /// The product whose prices are compared.
  int? compared;
  int _load = 0;
  final _compareAnchor = GlobalKey();

  DateTime get today => restaurantNotifier.value?.today ?? DateTime.now();
  DateTime get start => from ?? DateTime(end.year, end.month, end.day - 29);
  DateTime get end => to ?? today;
  bool get invalidPeriod => start.isAfter(end);

  @override
  void initState() {
    super.initState();
    _restoreFilters().whenComplete(reload);
  }

  Future<void> _restoreFilters() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(_storageKey);
      if (saved == null || saved.length != 4) return;
      from = parseCivilDate(saved[0]);
      to = parseCivilDate(saved[1]);
      supplierId = int.tryParse(saved[2]);
      categoryId = int.tryParse(saved[3]);
    } catch (_) {
      // Storage unavailable: the default filters.
    }
  }

  Future<void> _saveFilters() async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_storageKey, [
        from == null ? '' : civilDate(from!),
        to == null ? '' : civilDate(to!),
        '${supplierId ?? ''}',
        '${categoryId ?? ''}',
      ]);
    } catch (_) {
      // Not remembered.
    }
  }

  void _filter(VoidCallback change) {
    setState(change);
    _saveFilters();
    reload();
  }

  @override
  Future<void> reload() async {
    if (!mounted || invalidPeriod) return;
    final load = ++_load;
    try {
      final results = await Future.wait<Object>([
        ApiService.getPurchases(from: start, to: end, supplier: supplierId, category: categoryId),
        ApiService.getSuppliers(),
        ApiService.getCategories(),
        ApiService.getArticles(),
      ]);
      if (!mounted || load != _load) return;
      setState(() {
        report = results[0] as PurchaseReport;
        rows = PurchaseRow.group(report!.purchases);
        suppliers = results[1] as List<Supplier>;
        categories = results[2] as List<CategoryRules>;
        units = {for (final a in results[3] as List<Article>) a.id: a.unit};
        error = null;
      });
      // A remembered filter that no longer exists here.
      if ((supplierId != null && !suppliers.any((s) => s.id == supplierId)) ||
          (categoryId != null && !categories.any((c) => c.id == categoryId))) {
        _filter(() {
          if (!suppliers.any((s) => s.id == supplierId)) supplierId = null;
          if (!categories.any((c) => c.id == categoryId)) categoryId = null;
        });
      }
    } catch (e) {
      if (!mounted || load != _load || sessionController.value == null) return;
      setState(() => error = e);
    }
  }

  @override
  void onNavRequest(NavRequest request) {
    final id = request.articleId;
    if (id == null) return;
    setState(() {
      compared = id;
      expanded = id;
      supplierId = null;
      categoryId = null;
    });
    reload();
  }

  void _compare(int id) {
    setState(() => compared = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _compareAnchor.currentContext;
      if (target != null) Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 250), alignment: 0.1);
    });
  }

  String money(double value, AppLocalizations t) =>
      (restaurantNotifier.value?.currency ?? const Currency()).format(value, t.localeName);

  String range(double low, double high, AppLocalizations t) =>
      (restaurantNotifier.value?.currency ?? const Currency()).formatRange(low, high, t.localeName);

  String percent(double value, AppLocalizations t) =>
      '${value > 0 ? '+' : ''}${NumberFormat('0.#', t.localeName).format(value)} %';

  String categoryName(int id) => categories.where((c) => c.id == id).firstOrNull?.name ?? '—';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final data = report;
    final compact = MediaQuery.sizeOf(context).width < 768;

    return PageBody(onRefresh: reload, children: [
      PageHeader(eyebrow: t.productsInPeriod(rows.length), title: t.navInventory),
      const SizedBox(height: 24),
      _filters(t),
      if (error != null) ...[const SizedBox(height: 16), FormMessage(t.apiError(error!), isError: true)],
      if (compared != null) ...[
        const SizedBox(height: 24),
        _Comparison(key: _compareAnchor, article: compared!, page: this, onClose: () => setState(() => compared = null)),
      ],
      const SizedBox(height: 24),
      MetricBand(cells: [
        (label: t.totalPurchases, value: money(data?.total ?? 0, t), danger: false),
        (label: t.receivedQuantity, value: '${rows.fold(0, (sum, r) => sum + r.total.quantity)}', danger: false),
        (label: t.productsMetric, value: '${rows.length}', danger: false),
        (label: t.changedPrices, value: '${rows.where((r) => r.total.changed).length}', danger: false),
      ]),
      const SizedBox(height: 24),
      if (data == null)
        Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: error == null ? CircularProgressIndicator(color: kInk) : const SizedBox()),
        )
      else if (rows.isEmpty)
        EmptyState(title: t.noPurchase, hint: t.noPurchaseHint)
      else if (compact)
        for (final row in rows) ...[
          _Card(row: row, page: this),
          const SizedBox(height: 12),
        ]
      else
        _Table(page: this),
    ]);
  }

  Widget _filters(AppLocalizations t) {
    final sorted = [...suppliers]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return WebCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Eyebrow(t.periodTitle),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) => FieldGrid(
          columns: constraints.maxWidth >= 860 ? 4 : 2,
          children: [
            LabeledField(
              label: t.fromLabel,
              child: DateField(value: start, today: today, lastDate: end, onChanged: (v) => _filter(() => from = v)),
            ),
            LabeledField(
              label: t.toLabel,
              child: DateField(value: end, today: today, firstDate: start, lastDate: today, onChanged: (v) => _filter(() => to = v)),
            ),
            LabeledField(
              label: t.supplierLabel,
              child: MenuSelect<int>(
                value: supplierId ?? 0,
                options: [(value: 0, label: t.allSuppliers), for (final s in sorted) (value: s.id, label: s.name)],
                onChanged: (v) => _filter(() => supplierId = v == 0 ? null : v),
              ),
            ),
            LabeledField(
              label: t.categoryLabel,
              child: MenuSelect<int>(
                value: categoryId ?? 0,
                options: [(value: 0, label: t.allCategories), for (final c in categories) (value: c.id, label: c.name)],
                onChanged: (v) => _filter(() => categoryId = v == 0 ? null : v),
              ),
            ),
          ],
        )),
        if (invalidPeriod) ...[
          const SizedBox(height: 12),
          Text(t.badPeriod, style: TextStyle(fontSize: 12.2, color: kDanger)),
        ],
      ]),
    );
  }

  void toggle(PurchaseRow row) {
    if (row.expandable) setState(() => expanded = expanded == row.articleId ? null : row.articleId);
  }
}

const _numbers = TextStyle(fontSize: 14, fontFeatures: [FontFeature.tabularFigures()]);

/// Web desktop table. Scrolls sideways when narrower than the web's 52 rem.
class _Table extends StatelessWidget {
  const _Table({required this.page});
  final _InventoryPageState page;

  static const _flex = [24, 24, 20, 10, 18, 16];

  static Widget cells(List<Widget> children) => Row(children: [
    for (var i = 0; i < children.length; i++)
      Expanded(
        flex: _flex[i],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(alignment: i >= 3 ? Alignment.centerRight : Alignment.centerLeft, child: children[i]),
        ),
      ),
  ]);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final head = [t.productFieldLabel, t.columnSuppliers, t.categoryLabel, t.quantityShort, t.unitPrice, t.columnTotal];
    final table = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLineStrong))),
        child: cells([
          for (final title in head)
            Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.3, fontWeight: FontWeight.w600, letterSpacing: 1.5, color: kMuted)),
        ]),
      ),
      for (final row in page.rows) ...[
        InkWell(
          onTap: row.expandable ? () => page.toggle(row) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
            child: cells([
              Row(children: [
                SizedBox(
                  width: 13,
                  child: row.expandable
                      ? Icon(page.expanded == row.articleId ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 13, color: kMuted)
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(row.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14))),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row.suppliers.first.name.isEmpty ? t.noSupplierName : row.suppliers.first.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: kInkSoft)),
                if (row.suppliers.length > 1)
                  Text(t.otherSuppliers(row.suppliers.length - 1), style: TextStyle(fontSize: 11, color: kMuted)),
              ]),
              Text(page.categoryName(row.categoryId), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: kMuted)),
              Text('${row.total.quantity}', style: _numbers),
              _PriceTrend(row: row, page: page),
              Text(page.money(row.total.amount, t), textAlign: TextAlign.right, style: _numbers),
            ]),
          ),
        ),
        if (page.expanded == row.articleId && row.expandable)
          Container(
            color: kSurface,
            padding: const EdgeInsets.all(16),
            child: _Detail(row: row, page: page),
          ),
      ],
    ]);
    return Container(
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: math.max(832, constraints.maxWidth), child: table),
      )),
    );
  }
}

/// One price, or the range with how it moved (or "by supplier").
class _PriceTrend extends StatelessWidget {
  const _PriceTrend({required this.row, required this.page});
  final PurchaseRow row;
  final _InventoryPageState page;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final stats = row.total;
    if (!stats.changed) return Text(page.money(stats.max, t), textAlign: TextAlign.right, style: _numbers);
    final spread = row.suppliers.length > 1 && stats.delta == 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text(page.range(stats.min, stats.max, t), textAlign: TextAlign.right, style: _numbers),
      if (spread)
        Text(t.bySupplierSpread, style: TextStyle(fontSize: 10, color: kMuted))
      else
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(stats.delta > 0 ? Icons.trending_up : Icons.trending_down, size: 12, color: kMuted),
          const SizedBox(width: 4),
          Text(page.percent(stats.delta, t), style: TextStyle(fontSize: 10, color: kMuted)),
        ]),
    ]);
  }
}

/// An opened product: each supplier with its dated prices.
class _Detail extends StatelessWidget {
  const _Detail({required this.row, required this.page});
  final PurchaseRow row;
  final _InventoryPageState page;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final unit = page.units[row.articleId] ?? '';
    final small = TextStyle(fontSize: 11.8, color: kMuted, fontFeatures: const [FontFeature.tabularFigures()]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final supplier in row.suppliers) ...[
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 4, children: [
          Text(supplier.name.isEmpty ? t.noSupplierName : supplier.name, style: const TextStyle(fontSize: 13)),
          Text(
            '${supplier.stats.quantity} $unit · ${t.totalSpent} : ${page.money(supplier.stats.amount, t)} · '
            '${supplier.stats.changed ? '${page.money(supplier.stats.first, t)} → ${page.money(supplier.stats.last, t)} ${page.percent(supplier.stats.delta, t)}' : t.atPrice(page.money(supplier.stats.last, t))}',
            style: small,
          ),
        ]),
        const SizedBox(height: 8),
        for (var i = 0; i < supplier.stats.lots.length; i++)
          Container(
            padding: const EdgeInsets.only(left: 12, top: 3, bottom: 5),
            decoration: BoxDecoration(border: i == supplier.stats.lots.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
            child: Row(children: [
              Text(civilDate(supplier.stats.lots[i].receivedAt), style: small),
              const SizedBox(width: 12),
              Expanded(child: Text(supplier.stats.lots[i].code, maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(color: kInkSoft))),
              const SizedBox(width: 12),
              // Wraps under itself with large amounts on a narrow phone.
              Flexible(child: Text('${supplier.stats.lots[i].quantity} × ${page.money(supplier.stats.lots[i].unitPrice, t)}',
                  textAlign: TextAlign.end, style: small.copyWith(color: kInk))),
            ]),
          ),
        const SizedBox(height: 16),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          style: ghostButtonStyle(),
          onPressed: () => page._compare(row.articleId),
          icon: const Icon(Icons.compare_arrows, size: 14),
          label: Text(t.allPrices.toUpperCase()),
        ),
      ),
    ]);
  }
}

/// The web's phone card.
class _Card extends StatelessWidget {
  const _Card({required this.row, required this.page});
  final PurchaseRow row;
  final _InventoryPageState page;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final open = page.expanded == row.articleId && row.expandable;
    final suppliers = row.suppliers.length > 1
        ? t.suppliersCount(row.suppliers.length)
        : (row.suppliers.first.name.isEmpty ? t.noSupplierName : row.suppliers.first.name);
    final stats = row.total;
    Widget cell(String label, String value) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(), style: TextStyle(fontSize: 8.8, letterSpacing: 1.4, color: kMuted)),
        const SizedBox(height: 2),
        Text(value, style: _numbers.copyWith(fontSize: 13.4)),
      ]),
    );
    return WebCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: row.expandable ? () => page.toggle(row) : null,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
                Text('$suppliers · ${page.categoryName(row.categoryId)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: kMuted)),
              ]),
            ),
            if (row.expandable) Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 15, color: kMuted),
          ]),
        ),
        const SizedBox(height: 12),
        const Rule(),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          cell(t.quantityShort, '${stats.quantity}'),
          cell(t.unitPrice, stats.changed ? page.range(stats.min, stats.max, t) : page.money(stats.max, t)),
          cell(t.columnTotal, page.money(stats.amount, t)),
        ]),
        if (open) ...[
          const SizedBox(height: 12),
          const Rule(),
          const SizedBox(height: 12),
          _Detail(row: row, page: page),
        ],
      ]),
    );
  }
}

/// kovo: every supplier's latest, lowest and highest price for one product,
/// whatever the period shown.
class _Comparison extends StatefulWidget {
  const _Comparison({super.key, required this.article, required this.page, required this.onClose});
  final int article;
  final _InventoryPageState page;
  final VoidCallback onClose;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  List<SupplierPrice>? prices;
  String name = '';
  Object? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_Comparison old) {
    super.didUpdateWidget(old);
    if (old.article != widget.article) {
      prices = null;
      _load();
    }
  }

  Future<void> _load() async {
    final article = widget.article;
    try {
      final results = await Future.wait<Object>([ApiService.getPriceHistory(article), ApiService.getArticle(article)]);
      if (!mounted || article != widget.article) return;
      setState(() {
        prices = results[0] as List<SupplierPrice>;
        name = (results[1] as Article).name;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final page = widget.page;
    final list = prices;
    return WebCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Eyebrow(t.priceCompare),
              const SizedBox(height: 8),
              Text(name, style: displayStyle(20)),
            ]),
          ),
          SquareIconButton(icon: Icons.close, size: 36, iconSize: 16, tooltip: t.closeLabel, onTap: widget.onClose),
        ]),
        const SizedBox(height: 12),
        if (error != null)
          FormMessage(t.apiError(error!), isError: true)
        else if (list == null)
          Center(child: CircularProgressIndicator(color: kInk))
        else if (list.isEmpty)
          Text(t.noPriceHistory, style: TextStyle(fontSize: 13, color: kMuted))
        else
          // Cheapest latest price first (the server's order).
          for (var i = 0; i < list.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(border: i == list.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
              child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 24, runSpacing: 8, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    list[i].active ? list[i].name : '${list[i].name} (${t.inactiveSupplier})',
                    style: TextStyle(fontSize: 14, color: list[i].active ? kInk : kMuted),
                  ),
                  Text(
                    '${t.pricedLots(list[i].lots)}${list[i].latestAt == null ? '' : ' · ${formatDay(context, list[i].latestAt!)}'}',
                    style: TextStyle(fontSize: 11.5, color: kMuted),
                  ),
                ]),
                Wrap(spacing: 24, runSpacing: 4, children: [
                  for (final (label, value) in [
                    (t.latestPrice, list[i].latest), (t.lowestPrice, list[i].lowest), (t.highestPrice, list[i].highest),
                  ])
                    Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                      Text(label.toUpperCase(), style: TextStyle(fontSize: 8.8, letterSpacing: 1.4, color: kMuted)),
                      Text(page.money(value, t), style: _numbers),
                    ]),
                ]),
              ]),
            ),
      ]),
    );
  }
}