import 'dart:async';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/delivery_models.dart';
import 'package:economat/api/models/history_entries.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/filters.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/components/widgets/tab_page.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web HistoryView: every movement, newest first, with date, type, product,
/// user and text filters. kovo pages it (`/api/movements/`, needs
/// `view_history`): the next page loads near the end of the list. A
/// delivery's entries make one row that opens into its lots.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

const _types = ['entry', 'kitchen_exit', 'loss', 'deletion', 'correction'];

class _HistoryPageState extends State<HistoryPage> with TabPage<HistoryPage> {
  @override
  AppTab get tab => AppTab.history;

  DateTime? from;
  DateTime? to;
  String type = '';
  int articleId = 0;
  int userId = 0;
  final search = TextEditingController();
  Timer? _typing;

  final rows = <MovementItem>[];
  int total = 0;
  int _page = 0;
  bool hasNext = false;
  bool loading = false;
  Object? error;
  int _load = 0;

  List<Article> articles = const [];

  /// For the user filter: every account (admins), else the names in the rows.
  final people = <int, String>{};

  /// Recent deliveries by reference, for their supplier and expiry dates.
  Map<String, DeliveryRecord> deliveries = const {};

  String? expanded;
  final _scroll = ScrollController();

  DateTime get today => restaurantNotifier.value?.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    reload();
  }

  @override
  void dispose() {
    _typing?.cancel();
    _scroll.dispose();
    search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 600) _loadMore();
  }

  Map<String, String> get _filters => {
    if (from != null) 'from': civilDate(from!),
    if (to != null) 'to': civilDate(to!),
    if (type.isNotEmpty) 'type': type,
    if (articleId != 0) 'article': '$articleId',
    if (userId != 0) 'user': '$userId',
    if (search.text.trim().isNotEmpty) 'q': search.text.trim(),
  };

  /// Everything again: coming back to the page, or pulling to refresh.
  @override
  Future<void> reload() {
    _loadNames();
    return _search();
  }

  /// What the rows are named after: products, accounts, deliveries.
  Future<void> _loadNames() async {
    final user = sessionController.value?.user;
    if (user == null) return;
    try {
      final results = await Future.wait<Object?>([
        ApiService.getArticles(),
        user.isAdmin ? ApiService.getUsers() : Future.value(null),
        user.hasAnyPermission(const ['validate_deliveries']) ? ApiService.getLatestDeliveries(200) : Future.value(null),
      ]);
      if (!mounted) return;
      setState(() {
        articles = results[0] as List<Article>;
        for (final account in results[1] as List<ManagedUser>? ?? const []) {
          people[account.id] = account.name;
        }
        deliveries = {for (final d in results[2] as List<DeliveryRecord>? ?? const []) d.reference: d};
      });
    } catch (_) {
      // The rows still carry their product's and author's names.
    }
  }

  /// The first page with the current filters.
  Future<void> _search() async {
    final load = ++_load;
    if (sessionController.value == null) return;
    setState(() => loading = true);
    try {
      final page = await ApiService.getMovements(_filters);
      if (!mounted || load != _load) return;
      setState(() {
        rows
          ..clear()
          ..addAll(page.rows);
        total = page.count;
        hasNext = page.hasNext;
        _page = 1;
        _notePeople(page.rows);
        error = null;
        loading = false;
      });
    } catch (e) {
      if (!mounted || load != _load || sessionController.value == null) return;
      setState(() {
        error = e;
        loading = false;
      });
    }
  }

  void _notePeople(List<MovementItem> added) {
    for (final m in added) {
      if (m.userId != null && m.userName.isNotEmpty) people.putIfAbsent(m.userId!, () => m.userName);
    }
  }

  Future<void> _loadMore() async {
    if (loading || !hasNext) return;
    final load = _load;
    setState(() => loading = true);
    try {
      final page = await ApiService.getMovements(_filters, page: _page + 1);
      if (!mounted || load != _load) return;
      // Lines added meanwhile shift the pages: none twice.
      final known = {for (final r in rows) r.id};
      final added = page.rows.where((r) => !known.contains(r.id)).toList();
      setState(() {
        rows.addAll(added);
        total = page.count;
        hasNext = page.hasNext;
        _page++;
        _notePeople(added);
        error = null;
        loading = false;
      });
    } catch (e) {
      if (!mounted || load != _load || sessionController.value == null) return;
      setState(() {
        error = e;
        loading = false;
        hasNext = false; // the button below tries again from the start
      });
    }
  }

  void _filter(VoidCallback change) {
    setState(change);
    _search();
  }

  void _typed(String _) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 350), _search);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final entries = HistoryEntry.group(rows);
    final units = {for (final a in articles) a.id: a.unit};

    return LayoutBuilder(builder: (context, constraints) {
      final side = pageSidePadding(constraints.maxWidth);
      final extra = (constraints.maxWidth - kPageMaxWidth) / 2;
      final padding = extra > 0 ? extra + side : side;
      final wide = constraints.maxWidth - padding * 2 >= 640;

      return RefreshIndicator(
        onRefresh: reload,
        color: kInk,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 28, padding, 24),
              sliver: SliverList.list(children: [
                PageHeader(eyebrow: t.operationsShown(total), title: t.navHistory, subtitle: t.historySubtitle),
                const SizedBox(height: 24),
                _filterCard(t),
                if (error != null) ...[const SizedBox(height: 16), FormMessage(t.apiError(error!), isError: true)],
              ]),
            ),
            if (entries.isEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: padding),
                sliver: SliverToBoxAdapter(
                  child: loading
                      ? Padding(padding: const EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: kInk)))
                      : EmptyState(title: t.noOperation, hint: t.noOperationHint),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: padding),
                sliver: DecoratedSliver(
                  decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
                  sliver: SliverList.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => Container(height: 1, color: kLine),
                    itemBuilder: (context, i) {
                      final entry = entries[i];
                      final key = entry.isDelivery ? entry.first.note : '${entry.first.id}';
                      return _EntryRow(
                        key: ValueKey(key),
                        entry: entry,
                        units: units,
                        delivery: entry.isDelivery ? deliveries[entry.first.note] : null,
                        wide: wide,
                        open: expanded == key,
                        onToggle: () => setState(() => expanded = expanded == key ? null : key),
                      );
                    },
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 16, padding, 40),
              sliver: SliverToBoxAdapter(
                child: rows.isNotEmpty && (hasNext || (error != null && !loading))
                    ? Center(
                        child: OutlinedButton(
                          style: hoverFillStyle(),
                          onPressed: loading ? null : (hasNext ? _loadMore : _search),
                          child: Text((hasNext ? t.loadMore : t.retry).toUpperCase()),
                        ),
                      )
                    : loading && rows.isNotEmpty
                        ? Center(child: CircularProgressIndicator(color: kInk))
                        : const SizedBox(),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _filterCard(AppLocalizations t) {
    final sortedPeople = people.entries.toList()..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return WebCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, constraints) => FieldGrid(
          columns: constraints.maxWidth >= 1100 ? 5 : (constraints.maxWidth >= 560 ? 2 : 1),
          children: [
            LabeledField(
              label: t.fromLabel,
              child: DateField(value: from, today: today, lastDate: to, clearable: true, onChanged: (v) => _filter(() => from = v)),
            ),
            LabeledField(
              label: t.toLabel,
              child: DateField(value: to, today: today, firstDate: from, clearable: true, onChanged: (v) => _filter(() => to = v)),
            ),
            LabeledField(
              label: t.typeLabel,
              child: MenuSelect<String>(
                value: type,
                options: [(value: '', label: t.allTypes), for (final v in _types) (value: v, label: movementTypeLabel(t, v))],
                onChanged: (v) => _filter(() => type = v),
              ),
            ),
            LabeledField(
              label: t.productFieldLabel,
              child: MenuSelect<int>(
                value: articleId,
                options: [(value: 0, label: t.allProducts), for (final a in articles) (value: a.id, label: a.name)],
                onChanged: (v) => _filter(() => articleId = v),
              ),
            ),
            LabeledField(
              label: t.userLabel,
              child: MenuSelect<int>(
                value: userId,
                options: [(value: 0, label: t.allUsers), for (final p in sortedPeople) (value: p.key, label: p.value)],
                onChanged: (v) => _filter(() => userId = v),
              ),
            ),
          ],
        )),
        const SizedBox(height: 16),
        UnderlineSearch(controller: search, hint: t.searchHistory, onChanged: _typed, onSubmitted: (_) => _search()),
      ]),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    super.key, required this.entry, required this.units, required this.delivery,
    required this.wide, required this.open, required this.onToggle,
  });
  final HistoryEntry entry;
  final Map<int, String> units;
  final DeliveryRecord? delivery;

  /// The web's three columns; stacked on a phone.
  final bool wide;
  final bool open;
  final VoidCallback onToggle;

  String _detail(BuildContext context, AppLocalizations t, MovementItem m) {
    final lot = m.lotUnknown ? t.lotUnknown : m.lotCode;
    final expiryAfter = m.details.containsKey('expiry_after');
    String day(Object? value) {
      final date = parseCivilDate(value);
      return date == null ? '—' : formatDay(context, date);
    }
    return [
      m.note.isEmpty ? t.noReason : m.note,
      // The quantity before and after, unless the lot is unknown.
      if (m.type == 'correction' && m.before != null && m.after != null && m.before != m.after && !m.lotUnknown)
        t.quantityChange(m.before!, m.after!),
      if (expiryAfter) t.expiryChange(day(m.details['expiry_before']), day(m.details['expiry_after'])),
      ?lot,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final m = entry.first;
    final isDelivery = entry.isDelivery;
    final names = [for (final x in entry.movements) x.articleName];

    final title = !isDelivery
        ? m.articleName
        : names.toSet().length <= 2 ? names.toSet().join(', ') : t.productsInDelivery(names.toSet().length);
    final detail = isDelivery
        ? [m.note, ?delivery?.supplierName, t.deliveryLots(entry.movements.length)].join(' · ')
        : _detail(context, t, m);
    final quantity = isDelivery
        ? null
        : '${m.type == 'correction' ? m.signedQuantity : '${m.quantity}'} ${units[m.articleId] ?? ''}'.trim();

    final badge = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      StatusBadge(movementTypeLabel(t, m.type), dot: false),
      const SizedBox(height: 8),
      Text(formatDayTime(context, m.createdAt), style: TextStyle(fontSize: 10.9, color: kMuted)),
    ]);
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
      const SizedBox(height: 4),
      Text(detail, style: TextStyle(fontSize: 11.8, height: 1.5, color: kMuted)),
    ]);
    final side = Row(mainAxisSize: MainAxisSize.min, children: [
      if (quantity != null) ...[Text(quantity, style: numericStyle(14)), const SizedBox(width: 8)],
      Flexible(child: Text(m.userName.isEmpty ? t.systemUser : m.userName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.9, color: kMuted))),
      if (isDelivery) ...[
        const SizedBox(width: 8),
        Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 15, color: kMuted),
      ],
    ]);

    final head = wide
        ? Row(children: [
            SizedBox(width: MediaQuery.textScalerOf(context).scale(128), child: badge),
            const SizedBox(width: 12),
            Expanded(child: text),
            const SizedBox(width: 12),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 260), child: side),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [badge, const SizedBox(height: 12), text, const SizedBox(height: 12), side]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(
        onTap: isDelivery ? onToggle : null,
        child: Padding(padding: const EdgeInsets.all(16), child: head),
      ),
      if (open && isDelivery)
        Container(
          color: kSurface,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            for (final line in entry.movements) _line(context, t, line),
          ]),
        ),
    ]);
  }

  Widget _line(BuildContext context, AppLocalizations t, MovementItem line) {
    final Lot? lot = delivery?.lots.where((l) => l.id == line.lotId).firstOrNull;
    final expiry = lot?.expiryDate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              StatusBadge(t.typeEntry, dot: false),
              Text(line.articleName, style: const TextStyle(fontSize: 13.8)),
            ]),
            if (line.lotCode != null)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(line.lotCode!, style: TextStyle(fontSize: 11.2, color: kMuted))),
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${line.quantity} ${units[line.articleId] ?? ''}'.trim(), style: numericStyle(13.8)),
          if (expiry != null) Text(t.expiresOn(formatDay(context, expiry)), style: TextStyle(fontSize: 10.9, color: kMuted)),
        ]),
      ]),
    );
  }
}