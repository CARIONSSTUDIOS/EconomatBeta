import 'dart:math' as math;

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/filters.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/semicircle_gauge.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/components/widgets/tab_page.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/stock/product_sheet.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web StockView: category chips, status tabs and search; the gauge and the
/// product index on the left, the chosen product's sheet on the right. On a
/// phone, a list whose products open their sheet as a page.
class StockPage extends StatefulWidget {
  const StockPage({super.key});
  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> with TabPage<StockPage> {
  @override
  AppTab get tab => AppTab.stock;

  List<Article>? articles;
  List<CategoryRules> categories = const [];
  Object? error;
  String? notice;

  final search = TextEditingController();
  int? categoryId; // null = all
  String? status; // null = all
  int? selectedId;

  /// A product asked for by another page, opened once the list is there.
  int? _wanted;
  int _load = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Future<void> reload() async {
    final load = ++_load;
    try {
      final results = await Future.wait<Object>([ApiService.getArticles(), ApiService.getCategories()]);
      if (!mounted || load != _load) return;
      setState(() {
        articles = results[0] as List<Article>;
        categories = results[1] as List<CategoryRules>;
        if (categoryId != null && !categories.any((c) => c.id == categoryId)) categoryId = null;
        error = null;
      });
      _openWanted();
    } catch (e) {
      if (!mounted || load != _load || sessionController.value == null) return;
      setState(() => error = e);
    }
  }

  @override
  void onNavRequest(NavRequest request) {
    if (request.articleId == null) return;
    _wanted = request.articleId;
    _openWanted();
  }

  void _openWanted() {
    final id = _wanted;
    if (id == null || articles == null || !articles!.any((a) => a.id == id)) return;
    _wanted = null;
    _resetFilters();
    setState(() => selectedId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _compact(context)) _openPage(id);
    });
  }

  void _resetFilters() => setState(() {
    categoryId = null;
    status = null;
    search.clear();
  });

  /// The web's order: the most urgent status first, then the name.
  List<Article> get _filtered {
    final query = search.text.trim().toLowerCase();
    return [
      for (final a in articles ?? const <Article>[])
        if ((categoryId == null || a.categoryId == categoryId) &&
            (status == null || a.status == status) &&
            (query.isEmpty || a.name.toLowerCase().contains(query)))
          a,
    ]..sort((a, b) {
        final byStatus = (kProductStatusOrder[a.status] ?? 9).compareTo(kProductStatusOrder[b.status] ?? 9);
        return byStatus != 0 ? byStatus : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }

  /// The web's lists (below 768 px, or a phone sideways): no room for two
  /// columns side by side.
  static bool _compact(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return verticalHinge(context) == null && (size.width < 768 || isCompactLandscape(size));
  }

  /// Two columns from 900 px, or one per screen.
  static bool _twoColumns(BuildContext context) =>
      !_compact(context) && (verticalHinge(context) != null || MediaQuery.sizeOf(context).width >= 900);

  Future<void> _openPage(int id) async {
    setState(() => selectedId = id);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductSheetPage(articleId: id)));
  }

  void _select(int id) {
    if (_twoColumns(context)) {
      setState(() => selectedId = id);
    } else {
      _openPage(id);
    }
  }

  Future<void> _deleteCategory(CategoryRules category) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await confirmDialog(context,
        title: t.deleteCategoryTitle, message: t.deleteCategoryMessage(category.name), confirmLabel: t.genericDelete);
    if (!confirmed || !mounted) return;
    try {
      await ApiService.deleteCategory(category.id);
      if (!mounted) return;
      setState(() {
        if (categoryId == category.id) categoryId = null;
        notice = null;
      });
      notifyDataChanged();
    } catch (e) {
      if (mounted) setState(() => notice = t.apiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final list = articles;

    if (list == null) {
      return PageBody(onRefresh: reload, children: [
        PageHeader(eyebrow: t.navStock, title: t.stockTitle),
        const SizedBox(height: 32),
        if (error != null)
          EmptyState(title: t.apiError(error!), action: OutlinedButton(style: hoverFillStyle(), onPressed: reload, child: Text(t.retry.toUpperCase())))
        else
          Padding(padding: const EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: kInk))),
      ]);
    }

    final filtered = _filtered;
    final selected = filtered.where((a) => a.id == selectedId).firstOrNull ?? filtered.firstOrNull;
    final user = sessionController.value?.user;
    final canDelete = user?.hasAnyPermission(const ['manage_categories']) ?? false;
    final compact = _compact(context);

    final searchField = SizedBox(
      width: compact ? double.infinity : 320,
      child: UnderlineSearch(controller: search, hint: t.searchHint, onChanged: (_) => setState(() {})),
    );

    return PageBody(onRefresh: reload, children: [
      PageHeader(eyebrow: t.visibleProducts(filtered.length), title: t.stockTitle, trailing: searchField),
      const SizedBox(height: 32),
      FilterChips(deleteTooltip: t.deleteCategoryTitle, items: [
        (label: t.allFilter, selected: categoryId == null, onTap: () => setState(() => categoryId = null), onDelete: null),
        for (final c in categories)
          (
            label: c.name,
            selected: categoryId == c.id,
            onTap: () => setState(() => categoryId = c.id),
            onDelete: canDelete && !list.any((a) => a.categoryId == c.id) ? () => _deleteCategory(c) : null,
          ),
      ]),
      const SizedBox(height: 12),
      UnderlineTabs<String?>(
        value: status,
        onChanged: (value) => setState(() => status = value),
        options: [
          (value: null, label: t.allFilter),
          for (final s in const ['critical', 'low_stock', 'expiring_soon', 'stable', 'expired'])
            (value: s, label: productStatusLabel(t, s)),
        ],
      ),
      if (notice != null) ...[const SizedBox(height: 12), FormMessage(notice!, isError: true)],
      if (error != null) ...[const SizedBox(height: 12), FormMessage(t.apiError(error!), isError: true)],
      const SizedBox(height: 32),
      if (selected == null)
        EmptyState(
          title: t.noVisibleProduct,
          hint: t.noVisibleProductHint,
          action: OutlinedButton(style: hoverFillStyle(), onPressed: _resetFilters, child: Text(t.resetFilters.toUpperCase())),
        )
      else if (compact)
        _ProductList(products: filtered, onOpen: _openPage)
      else if (!_twoColumns(context))
        _IndexColumn(products: filtered, selected: selected, categories: categories, onSelect: _select, gaugeSelect: _select)
      else
        _Columns(
          left: _IndexColumn(
            products: filtered,
            selected: selected,
            categories: categories,
            onSelect: _select,
            // The gauge only picks; the sheet is already beside it.
            gaugeSelect: (id) => setState(() => selectedId = id),
          ),
          right: ProductSheetView(key: ValueKey(selected.id), articleId: selected.id),
        ),
    ]);
  }
}

/// The web's two columns, each scrolling on its own so the sheet stays in
/// view (max height: the window less the bars).
class _Columns extends StatelessWidget {
  const _Columns({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final two = TwoColumns(breakpoint: 0, ratio: 0.488, left: left, right: right);
    // A short window: one scroll for the whole page reads better.
    if (height < 640) return two;
    final column = math.max(440.0, height - 176);
    return TwoColumns(
      breakpoint: 0,
      ratio: 0.488,
      left: SizedBox(height: column, child: SingleChildScrollView(primary: false, child: left)),
      right: SizedBox(height: column, child: SingleChildScrollView(primary: false, child: right)),
    );
  }
}

/// The gauge over the product index.
class _IndexColumn extends StatelessWidget {
  const _IndexColumn({
    required this.products, required this.selected, required this.categories,
    required this.onSelect, required this.gaugeSelect,
  });
  final List<Article> products;
  final Article selected;
  final List<CategoryRules> categories;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> gaugeSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final category = categories.where((c) => c.id == selected.categoryId).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SemiCircleGauge(
        semanticLabel: t.gaugeLabel,
        slices: [for (final p in products) (id: p.id, color: productStatusColor(p.status), tooltip: p.name)],
        selectedId: selected.id,
        onSelect: gaugeSelect,
        name: selected.name,
        value: '${selected.quantity}',
        unit: category == null ? selected.unit : '${selected.unit} · ${category.name}',
      ),
      const SizedBox(height: 24),
      Eyebrow(t.productIndex),
      const SizedBox(height: 12),
      const Rule(),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        // Web: 3 columns from 1280 px of window, 2 below.
        final columns = constraints.maxWidth >= 560 ? 3 : (constraints.maxWidth >= 300 ? 2 : 1);
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final p in products)
            SizedBox(width: width, child: _ProductCard(product: p, active: p.id == selected.id, onTap: () => onSelect(p.id))),
        ]);
      }),
    ]);
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.active, required this.onTap});
  final Article product;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: active ? kSurface : kPaper, border: Border.all(color: active ? kInk : kLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.4)),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${product.quantity}', style: numericStyle(24)),
              TextSpan(text: ' ${product.unit}', style: TextStyle(fontSize: 11.2, color: kMuted)),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          ProductStatusBadge(product.status),
        ]),
      ),
    ),
  );
}

/// The web's phone list.
class _ProductList extends StatelessWidget {
  const _ProductList({required this.products, required this.onOpen});
  final List<Article> products;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
    child: Column(children: [
      for (var i = 0; i < products.length; i++)
        InkWell(
          onTap: () => onOpen(products[i].id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(border: i == products.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(products[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
                  Text('${products[i].quantity} ${products[i].unit}', style: TextStyle(fontSize: 11.8, color: kMuted)),
                ]),
              ),
              const SizedBox(width: 12),
              ProductStatusBadge(products[i].status),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 18, color: kFaint),
            ]),
          ),
        ),
    ]),
  );
}