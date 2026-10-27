import 'dart:ui';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/stock_rules.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

Future<void> showAlertsPanel(BuildContext context) {
  return showGeneralDialog(
    context: context,
    barrierLabel: 'Alerts',
    barrierColor: Colors.transparent,
    barrierDismissible: true, // enables Esc (the tap-outside is handled below)
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) {
      return Stack(
        children: [
          // Screen blur behind the panel
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(color: Colors.black.withValues(alpha: 0.15)),
            ),
          ),
          const _AlertsPanel(),
        ],
      );
    },
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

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
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 700;
      return Stack(children: [
        // Clickable background: tapping outside the panel closes it.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        Align(
          alignment: wide ? Alignment.centerRight : Alignment.center,
          child: Material(
            color: Colors.white,
            child: SizedBox(
              width: wide ? 480 : constraints.maxWidth,
              height: constraints.maxHeight,
              child: SafeArea(child: _buildContent(context)),
            ),
          ),
        ),
      ]);
    });
  }

  Widget _buildContent(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final all = alerts;

    final Widget body;
    if (all == null && error == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (all == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.apiError(error!), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: Text(t.retry)),
          ]),
        ),
      );
    } else {
      int count(AlertPriority p) => all.where((a) => a.priority == p).length;
      final filtered = filter == null ? all : all.where((a) => a.priority == filter).toList();

      body = ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          _PriorityCounters(
            blocking: count(AlertPriority.blocking),
            urgent: count(AlertPriority.urgent),
            attention: count(AlertPriority.attention),
            selected: filter,
            onSelected: (v) => setState(() => filter = v),
          ),
          if (all.isNotEmpty) ...[
            const SizedBox(height: 16),
            _NextActionCard(alert: all.first),
          ],
          const SizedBox(height: 20),
          _FilterTabs(
            selected: filter,
            shownCount: filtered.length,
            onSelected: (v) => setState(() => filter = v),
          ),
          Divider(height: 17, color: kLine),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text(t.stockCoverageOk, style: TextStyle(color: kMuted))),
            )
          else
            for (var i = 0; i < filtered.length; i++) ...[
              _AlertRow(alert: filtered[i]),
              if (i < filtered.length - 1) Divider(height: 1, color: kLine),
            ],
        ],
      );
    }

    return Column(children: [
      const _Header(),
      Expanded(child: body),
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.alertsEyebrow.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)),
            const SizedBox(height: 4),
            Text(t.actionQueue, style: const TextStyle(fontSize: 22)),
          ]),
        ),
        _CloseButton(onTap: () => Navigator.of(context).pop()),
      ]),
    );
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
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _cell(AlertPriority.blocking, blocking, t.tabBlocking)),
        const SizedBox(width: 1),
        Expanded(child: _cell(AlertPriority.urgent, urgent, t.tabUrgent)),
        const SizedBox(width: 1),
        Expanded(child: _cell(AlertPriority.attention, attention, t.kpiToWatch)),
      ]),
    );
  }

  Widget _cell(AlertPriority priority, int value, String label) {
    final dark = selected == priority;
    return InkWell(
      onTap: () => onSelected(dark ? null : priority),
      child: Container(
        color: dark ? kInk : const Color(0xFFF4F4F2),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$value', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w200, color: dark ? Colors.white : kInk)),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: dark ? Colors.white70 : kMuted)),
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
    final muted = TextStyle(fontSize: 12, color: kMuted);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.nextAction.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
        const SizedBox(height: 8),
        Text(alert.article.name, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 8),
        Text(alertMessage(t, alert), style: TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: kInk)),
            child: Text(alertTypeLabel(t, alert.kind).toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1)),
          ),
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

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.selected, required this.shownCount, required this.onSelected});
  final AlertPriority? selected;
  final int shownCount;
  final ValueChanged<AlertPriority?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Row(children: [
      Expanded(
        child: Wrap(spacing: 20, children: [
          _tab(t.allTab, selected == null, () => onSelected(null)),
          for (final p in AlertPriority.values)
            _tab(alertPriorityLabel(t, p), selected == p, () => onSelected(p)),
        ]),
      ),
      Text('$shownCount', style: TextStyle(fontSize: 12, color: kMuted)),
    ]);
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
          color: active ? kInk : kMuted,
        ),
      ),
    ),
  );
}

/// Web row: priority bar, name + priority, "code · type — message", action.
class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert});
  final StockAlert alert;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final code = alert.batch?.displayCode;
    final detail = '${code != null ? '$code · ' : ''}${alertTypeLabel(t, alert.kind)} — ${alertMessage(t, alert)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 2, height: 40, color: alertPriorityColor(alert.priority)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(alert.article.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
              ),
              const SizedBox(width: 8),
              Text(alertPriorityLabel(t, alert.priority).toUpperCase(),
                  style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: kMuted)),
            ]),
            const SizedBox(height: 2),
            Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        const SizedBox(width: 12),
        Text(alertActionLabel(t, alert.kind).toUpperCase(),
            style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: kMuted)),
      ]),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: AppLocalizations.of(context)!.closeLabel,
    child: InkWell(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
        child: Icon(Icons.close, size: 18, color: kInk),
      ),
    ),
  );
}
