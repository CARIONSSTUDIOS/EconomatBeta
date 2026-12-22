import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/side_panel.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web: AlertsPanel uses the wide panel.
Future<void> showAlertsPanel(BuildContext context) =>
    showSidePanel(context, label: 'Alerts', wide: true, builder: (_) => const _AlertsPanel());

class _AlertsPanel extends StatefulWidget {
  const _AlertsPanel();
  @override
  State<_AlertsPanel> createState() => _AlertsPanelState();
}

class _AlertsPanelState extends State<_AlertsPanel> {
  List<StockAlert>? alerts;
  Map<int, String> units = const {};
  Object? error;
  Object? readError;
  bool isMarkingAll = false;
  AlertPriority? filter; // null = all

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final loaded = await ApiService.getAlerts();
      alertsNotifier.value = loaded; // keeps the bell badge in sync
      if (!mounted) return;
      setState(() => alerts = loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e);
      return;
    }
    // Alerts don't carry the products' units: nice to have, not required.
    try {
      final articles = await ApiService.getArticles();
      if (mounted) setState(() => units = {for (final a in articles) a.id: a.unit});
    } catch (_) {}
  }

  void _apply(List<StockAlert> updated) {
    alertsNotifier.value = updated;
    if (mounted) setState(() => alerts = updated);
  }

  Future<void> _markRead(StockAlert alert) async {
    if (alert.read) return;
    setState(() => readError = null);
    try {
      await ApiService.markAlertRead(alert.id);
      _apply([for (final a in alerts!) a.id == alert.id ? a.asRead() : a]);
    } catch (e) {
      if (mounted) setState(() => readError = e);
    }
  }

  Future<void> _markAllRead() async {
    setState(() {
      isMarkingAll = true;
      readError = null;
    });
    try {
      await ApiService.markAllAlertsRead();
      _apply([for (final a in alerts!) a.asRead()]);
    } catch (e) {
      if (mounted) setState(() => readError = e);
    } finally {
      if (mounted) setState(() => isMarkingAll = false);
    }
  }

  /// Closes the panel on the page the alert is about: the price comparison,
  /// or the product's sheet. It is read once opened.
  void _open(StockAlert alert) {
    _markRead(alert);
    Navigator.of(context).pop();
    openTab(alert.kind == AlertKind.priceChange ? AppTab.inventory : AppTab.stock, articleId: alert.articleId);
  }

  void _scan(StockAlert alert) {
    _markRead(alert);
    Navigator.of(context).pop();
    openTab(AppTab.scan, lotCode: alert.lotCode);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final all = alerts;

    final Widget body;
    if (all == null && error == null) {
      body = Center(child: CircularProgressIndicator(color: kInk));
    } else if (all == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.apiError(error!), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(style: hoverFillStyle(), onPressed: _load, child: Text(t.retry.toUpperCase())),
          ]),
        ),
      );
    } else {
      int count(AlertPriority p) => all.where((a) => a.priority == p).length;
      final filtered = filter == null ? all : all.where((a) => a.priority == filter).toList();
      final unread = all.where((a) => !a.read).length;
      final next = all.firstOrNull;
      // Price suggestions only exist for people who see prices.
      final prices = sessionController.value?.user.hasAnyPermission(const ['view_prices']) ?? false;

      body = ListView(
        padding: SidePanel.bodyPadding,
        children: [
          _PriorityCounters(
            cells: [
              (AlertPriority.blocking, count(AlertPriority.blocking), t.countBlocking),
              (AlertPriority.urgent, count(AlertPriority.urgent), t.countUrgent),
              (AlertPriority.attention, count(AlertPriority.attention), t.kpiToWatch),
              if (prices) (AlertPriority.suggestion, count(AlertPriority.suggestion), t.countSuggestions),
            ],
            selected: filter,
            onSelected: (v) => setState(() => filter = v),
          ),
          if (next != null) ...[
            const SizedBox(height: 20),
            _NextActionCard(alert: next, unit: units[next.articleId] ?? '', onTap: () => _open(next)),
          ],
          const SizedBox(height: 20),
          _FilterTabs(
            priorities: [
              for (final p in AlertPriority.values)
                if (p != AlertPriority.suggestion || prices) p,
            ],
            selected: filter,
            shownCount: filtered.length,
            onSelected: (v) => setState(() => filter = v),
          ),
          if (unread > 0) ...[
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(t.unreadCount(unread), style: TextStyle(fontSize: 12, color: kMuted))),
              TextButton(
                style: ghostButtonStyle(),
                onPressed: isMarkingAll ? null : _markAllRead,
                child: Text(t.markAllRead.toUpperCase()),
              ),
            ]),
          ],
          if (readError != null) ...[
            const SizedBox(height: 8),
            Text(t.apiError(readError!), style: TextStyle(fontSize: 12.5, color: kDanger)),
          ],
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text(t.stockCoverageOk, style: TextStyle(fontSize: 14, color: kMuted))),
            )
          else
            for (var i = 0; i < filtered.length; i++)
              _AlertRow(
                alert: filtered[i],
                last: i == filtered.length - 1,
                onTap: () => _open(filtered[i]),
                onScan: filtered[i].lotCode == null ? null : () => _scan(filtered[i]),
              ),
        ],
      );
    }

    return SidePanel(eyebrow: t.alertsEyebrow, title: t.actionQueue, child: body);
  }
}

/// The counters double as filters (tap again to clear), like the web: four
/// across, two on a narrow panel.
class _PriorityCounters extends StatelessWidget {
  const _PriorityCounters({required this.cells, required this.selected, required this.onSelected});
  final List<(AlertPriority, int, String)> cells;
  final AlertPriority? selected;
  final ValueChanged<AlertPriority?> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final columns = constraints.maxWidth >= 480 ? cells.length : 2;
    return Container(
      decoration: BoxDecoration(color: kLine, border: Border.all(color: kLine)),
      child: Column(children: [
        for (var row = 0; row < cells.length; row += columns) ...[
          if (row > 0) const SizedBox(height: 1),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = row; i < row + columns; i++) ...[
                if (i > row) const SizedBox(width: 1),
                Expanded(child: i < cells.length ? _cell(cells[i]) : ColoredBox(color: kSurface)),
              ],
            ]),
          ),
        ],
      ]),
    );
  });

  Widget _cell((AlertPriority, int, String) cell) {
    final (priority, value, label) = cell;
    final dark = selected == priority;
    final fg = dark ? kOnInk : kInk;
    return InkWell(
      onTap: () => onSelected(dark ? null : priority),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: dark ? kInk : kSurface,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$value', style: numericStyle(24, color: fg)),
          const SizedBox(height: 8),
          Text(label.toUpperCase(),
              style: TextStyle(fontSize: 9.3, letterSpacing: 1.5, color: fg.withValues(alpha: 0.7))),
        ]),
      ),
    );
  }
}

/// Web "Prochaine action": the most urgent alert.
class _NextActionCard extends StatelessWidget {
  const _NextActionCard({required this.alert, required this.unit, required this.onTap});
  final StockAlert alert;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final quantity = alert.quantity;
    final muted = TextStyle(fontSize: 12.5, color: kMuted, fontFeatures: const [FontFeature.tabularFigures()]);
    return InkWell(
      onTap: onTap,
      child: Container(
      width: double.infinity,
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow(t.nextAction),
        const SizedBox(height: 8),
        Text(alert.articleName, style: displayStyle(18)),
        const SizedBox(height: 4),
        Text(alertMessage(t, alert), style: TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          AppChip(alertTypeLabel(t, alert.kind)),
          if (quantity != null) Text('$quantity $unit ${t.remaining.toLowerCase()}', style: muted),
          if (alert.lotExpiry != null) Text('${t.expiryShort} ${formatDay(context, alert.lotExpiry!)}', style: muted),
        ]),
      ]),
      ),
    );
  }
}

/// Web filter bar: rule above and below, underlined active tab, count on the right.
class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.priorities, required this.selected, required this.shownCount, required this.onSelected});
  final List<AlertPriority> priorities;
  final AlertPriority? selected;
  final int shownCount;
  final ValueChanged<AlertPriority?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: kLine))),
      child: Row(children: [
        Expanded(
          child: Wrap(spacing: 16, runSpacing: 4, children: [
            _tab(t.allFemale, selected == null, () => onSelected(null)),
            for (final p in priorities)
              _tab(alertPriorityLabel(t, p), selected == p, () => onSelected(p)),
          ]),
        ),
        Text('$shownCount', style: TextStyle(fontSize: 11.2, color: kFaint)),
      ]),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.2,
          letterSpacing: 1.6,
          color: active ? kInk : kMuted,
          decoration: active ? TextDecoration.underline : null,
          decorationColor: kInk,
        ),
      ),
    ),
  );
}

/// Web row: priority bar, name + priority, "code · type — message", action.
/// An unread one has a dot and bold name; opening it marks it read.
class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert, required this.last, required this.onTap, required this.onScan});
  final StockAlert alert;
  final bool last;
  final VoidCallback onTap;

  /// null without a lot.
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final code = alert.lotCode;
    final detail = '${code != null ? '$code · ' : ''}${alertTypeLabel(t, alert.kind)} — ${alertMessage(t, alert)}';
    final small = TextStyle(fontSize: 9.6, letterSpacing: 1.4, color: kMuted);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
        child: Row(children: [
          Container(width: 2, height: 40, color: alertPriorityColor(alert.priority)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (!alert.read) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: kInk, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    alert.articleName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14.7, fontWeight: alert.read ? FontWeight.w400 : FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Text(alertPriorityLabel(t, alert.priority).toUpperCase(), style: small),
              ]),
              const SizedBox(height: 2),
              Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.8, color: kMuted)),
            ]),
          ),
          const SizedBox(width: 12),
          Text(alertActionLabel(t, alert.kind).toUpperCase(), style: small),
          if (onScan != null) ...[
            const SizedBox(width: 8),
            SquareIconButton(icon: Icons.center_focus_weak, size: 36, iconSize: 15, tooltip: t.scanLotAction, onTap: onScan),
          ],
        ]),
      ),
    );
  }
}