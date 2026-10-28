import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/stock_rules.dart';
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
  Object? error;
  AlertPriority? filter; // null = all

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final results = await Future.wait([
        ApiService.getArticles(),
        ApiService.getBatches(),
        ApiService.getCategories(),
      ]);
      final computed = generateStockAlerts(
        articles: results[0] as List<Article>,
        batches: results[1] as List<Batch>,
        categories: results[2] as List<Category>,
      );
      stockAlertsNotifier.value = computed; // keeps the bell badge in sync
      if (!mounted) return;
      setState(() => alerts = computed);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e);
    }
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

      body = ListView(
        padding: SidePanel.bodyPadding,
        children: [
          _PriorityCounters(
            blocking: count(AlertPriority.blocking),
            urgent: count(AlertPriority.urgent),
            attention: count(AlertPriority.attention),
            selected: filter,
            onSelected: (v) => setState(() => filter = v),
          ),
          if (all.isNotEmpty) ...[
            const SizedBox(height: 20),
            _NextActionCard(alert: all.first),
          ],
          const SizedBox(height: 20),
          _FilterTabs(
            selected: filter,
            shownCount: filtered.length,
            onSelected: (v) => setState(() => filter = v),
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text(t.stockCoverageOk, style: TextStyle(fontSize: 14, color: kMuted))),
            )
          else
            for (var i = 0; i < filtered.length; i++) _AlertRow(alert: filtered[i], last: i == filtered.length - 1),
        ],
      );
    }

    return SidePanel(eyebrow: t.alertsEyebrow, title: t.actionQueue, child: body);
  }
}

/// The 3 counters double as filters (tap again to clear), like the web.
class _PriorityCounters extends StatelessWidget {
  const _PriorityCounters({
    required this.blocking, required this.urgent, required this.attention,
    required this.selected, required this.onSelected,
  });
  final int blocking;
  final int urgent;
  final int attention;
  final AlertPriority? selected;
  final ValueChanged<AlertPriority?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(color: kLine, border: Border.all(color: kLine)),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: _cell(AlertPriority.blocking, blocking, t.tabBlocking)),
          const SizedBox(width: 1),
          Expanded(child: _cell(AlertPriority.urgent, urgent, t.tabUrgent)),
          const SizedBox(width: 1),
          Expanded(child: _cell(AlertPriority.attention, attention, t.kpiToWatch)),
        ]),
      ),
    );
  }

  Widget _cell(AlertPriority priority, int value, String label) {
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
  const _NextActionCard({required this.alert});
  final StockAlert alert;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final batch = alert.batch;
    final unit = alert.article.unit;
    final muted = TextStyle(fontSize: 12.5, color: kMuted, fontFeatures: const [FontFeature.tabularFigures()]);
    return Container(
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow(t.nextAction),
        const SizedBox(height: 8),
        Text(alert.article.name, style: displayStyle(18)),
        const SizedBox(height: 4),
        Text(alertMessage(t, alert), style: TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          AppChip(alertTypeLabel(t, alert.kind)),
          // Web: the batch's remaining quantity when there is a batch, else the product's.
          Text(
            batch != null
                ? '${batch.quantity} $unit ${t.remaining.toLowerCase()}'
                : '${alert.productQuantity} $unit',
            style: muted,
          ),
          if (batch?.expiryDate != null)
            Text('${t.expiryShort} ${formatDay(context, batch!.expiryDate!)}', style: muted),
        ]),
      ]),
    );
  }
}

/// Web filter bar: rule above and below, underlined active tab, count on the right.
class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.selected, required this.shownCount, required this.onSelected});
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
            _tab(t.allTab, selected == null, () => onSelected(null)),
            for (final p in AlertPriority.values)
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
class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert, required this.last});
  final StockAlert alert;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final code = alert.batch?.displayCode;
    final detail = '${code != null ? '$code · ' : ''}${alertTypeLabel(t, alert.kind)} — ${alertMessage(t, alert)}';
    final small = TextStyle(fontSize: 9.6, letterSpacing: 1.4, color: kMuted);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
      child: Row(children: [
        Container(width: 2, height: 40, color: alertPriorityColor(alert.priority)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(alert.article.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
              ),
              const SizedBox(width: 8),
              Text(alertPriorityLabel(t, alert.priority).toUpperCase(), style: small),
            ]),
            const SizedBox(height: 2),
            Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.8, color: kMuted)),
          ]),
        ),
        const SizedBox(width: 12),
        Text(alertActionLabel(t, alert.kind).toUpperCase(), style: small),
      ]),
    );
  }
}