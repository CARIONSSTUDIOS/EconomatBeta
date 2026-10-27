import 'dart:async';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/stock_rules.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage ({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const _refreshEvery = Duration(seconds: 25);

  DashboardData? data;
  Object? error;
  bool isLoading = true;
  bool _inFlight = false;
  Timer? _refreshTimer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _load();
    _startPolling();
    // Web parity: poll only while the app is visible, and refetch as soon
    // as it comes back to the foreground / regains focus.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _startPolling();
        _load(silent: true);
      },
      onHide: _stopPolling,
    );
  }

  @override
  void dispose() {
    _stopPolling();
    _lifecycle.dispose();
    super.dispose();
  }

  void _startPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshEvery, (_) => _load(silent: true));
  }

  void _stopPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> _load({bool silent = false}) async {
    final user = sessionController.value?.user;
    if (user == null || _inFlight) return;
    _inFlight = true;

    if (!silent) setState(() => isLoading = true);

    try {
      final results = await Future.wait([
        ApiService.getArticles(),
        ApiService.getCategories(),
        ApiService.getBatches(),
        ApiService.getMovements(),
        ApiService.getDeliveries(),
      ]);
      final pending = user.isAdmin ? await ApiService.getPendingAccountsCount() : 0;

      if (!mounted) return;
      final built = DashboardData.build(
        user: user,
        articles: results[0] as List<Article>,
        categories: results[1] as List<Category>,
        batches: results[2] as List<Batch>,
        movements: results[3] as List<MovementItem>,
        deliveries: results[4] as List<DeliveryItem>,
        pendingAccounts: pending,
      );
      stockAlertsNotifier.value = built.alerts; // -> bell badge
      setState(() {
        data = built;
        error = null;
        isLoading = false;
      });
    } catch (e, st) {
      debugPrint('DASHBOARD ERROR: $e\n$st');
      if (!mounted) return;
      setState(() { error = e; isLoading = false; });
    } finally {
      _inFlight = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    if (isLoading && data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.apiError(error!), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: Text(t.retry)),
          ]),
        ),
      );
    }

    final d = data!;
    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(wide ? 32 : 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _DashboardHeader(data: d),
              const SizedBox(height: 24),
              _KpiGrid(data: d, wide:wide),
              const SizedBox(height: 24),
              if (d.topPriority != null) ...[
                _OperationalPriorityCard(alert: d.topPriority!),
                const SizedBox(height: 24),
              ],
              wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _WatchQueueCard(alerts: d.alerts)),
                const SizedBox(width: 24),
                Expanded(child: _RecentActivityCard(items: d.recentActivity)),
              ])
                  : Column(children: [
                _WatchQueueCard(alerts: d.alerts),
                const SizedBox(height: 24),
                _RecentActivityCard(items: d.recentActivity),
              ]),
              const SizedBox(height: 24),
              _ActiveRulesSection(stats: d.categoryStats),
              const SizedBox(height: 24),
            ]),
          ),
        );
      }),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader ({required this.data});
  final DashboardData data;

  static const _months = [
    '', 'JAN', 'FÉV', 'MAR', 'AVR', 'MAI', 'JUIN', 'JUIL', 'AOÛT', 'SEP', 'OCT', 'NOV', 'DÉC',
  ];

  String _dayPart(AppLocalizations t) {
    final h = DateTime.now().hour;
    if (h < 12) return t.dashboardMorning;
    if (h < 15) return t.dashboardNoon;
    if (h < 19) return t.dashboardAfternoon;
    return t.dashboardEvening;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final dateLabel = '${now.day.toString().padLeft(2, '0')} ${_months[now.month]} ${now.year}';

    return Wrap(
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        SizedBox(
          width: 420,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${t.dashboardServiceLabel.toUpperCase()} · $dateLabel',
                style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)
            ),
            const SizedBox(height: 8),
            Text(_dayPart(t), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w200)),
            const SizedBox(height: 8),
            Text(t.dashboardTagline, style: const TextStyle(fontSize: 15, color: kMuted)),
          ]),
        ),
        Wrap(spacing: 32, runSpacing: 12, children: [
          _MetaStat(label: t.stockCoverageLabel, value: _coverageLabel(t, data.stockCoverage)),
          _MetaStat(label: t.accountsLabel, value: _accountsLabel(t, data.accountsStatus)),
          _MetaStat(label: t.scanModeLabel, value: _scanLabel(t, data.scanMode)),
        ]),
      ],
    );
  }

  static String _coverageLabel(AppLocalizations t, StockCoverage c) => switch (c) {
    StockCoverage.ok => t.stockCoverageOk,
    StockCoverage.watch => t.stockCoverageWatch,
    StockCoverage.critical => t.stockCoverageCritical,
  };

  static String _accountsLabel(AppLocalizations t, AccountsStatus a) => switch (a) {
    AccountsStatus.upToDate => t.accountsUpToDate,
    AccountsStatus.actionNeeded => t.accountsActionNeeded,
    AccountsStatus.unknown => '—',
  };

  static String _scanLabel(AppLocalizations t, ScanMode s) => s == ScanMode.available ? t.scanAvailable : t.scanRestricted;
}

class _MetaStat extends StatelessWidget {
  const _MetaStat ({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
  ]);
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid ({required this.data, required this.wide});
  final DashboardData data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return StatStrip(
      cells: [
        _KpiContent(
          value: data.stockAlertCount,
          label: t.kpiThresholdAlerts,
          subtitle: t.kpiUrgent(data.urgentAlertCount),
        ),
        _KpiContent(
          value: data.deliveriesToday,
          label: t.kpiTodayDeliveries,
          subtitle: t.kpiBatchesCreated(data.lotsCreatedToday),
        ),
        _KpiContent(
          value: data.scansToday,
          label: t.kpiTodayScans,
          subtitle: t.kpiActivations(data.activationsToday),
        ),
        _KpiContent(
          value: data.outboundUnitsToday, label: t.kpiTodayOutbound, subtitle: t.kpiUnitsOut,
        ),
      ],
      columns: wide ? 4 : 2,
    );
  }
}

class _KpiContent extends StatelessWidget {
  const _KpiContent ({required this.value, required this.label, required this.subtitle});
  final int value;
  final String label;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(value.toString().padLeft(2, '0'), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w200)),
      const SizedBox(height: 8),
      Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
      const SizedBox(height: 2),
      Text(subtitle, style: const TextStyle(fontSize: 11, color: kMuted)),
    ],
  );
}

/// Web "Priorité opérationnelle": the product of the most urgent alert.
/// (The web falls back to the first product when there is no alert; here the
/// card is hidden instead, a "priority" with nothing to do is misleading.)
class _OperationalPriorityCard extends StatelessWidget {
  const _OperationalPriorityCard({required this.alert});
  final StockAlert alert;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final article = alert.article;
    final batch = alert.batch;
    final expiry = batch?.expiryDate;
    // Web: bar width = quantity / threshold, between 6% and 100%.
    final threshold = article.minThreshold < 1 ? 1 : article.minThreshold;
    final fill = (alert.productQuantity / threshold).clamp(0.06, 1.0).toDouble();

    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine), color: Colors.white),
      padding: const EdgeInsets.all(28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: kInk, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(t.operationalPriority.toUpperCase(),
              style: TextStyle(fontSize: 11, letterSpacing: 2, color: kInk, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 16),
        Text(article.name, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w300)),
        const SizedBox(height: 12),
        Text(
          t.priorityDetail(
            batch?.displayCode ?? t.toVerify,
            expiry != null ? formatDay(context, expiry) : t.toConfirm,
          ),
          style: TextStyle(fontSize: 15, color: kMuted),
        ),
        const SizedBox(height: 20),
        StatStrip(columns: 2, cells: [
          _LabelValue(label: t.remaining, value: '${alert.productQuantity} ${article.unit}'),
          _LabelValue(label: t.threshold, value: '${article.minThreshold} ${article.unit}'),
        ]),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: fill, minHeight: 3, backgroundColor: kLine, color: kInk),
      ]),
    );
  }
}

class _LabelValue extends StatelessWidget {
  const _LabelValue ({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 20)),
  ]);
}

/// Web "File d'attention": the first 6 alerts (every kind), most urgent first.
class _WatchQueueCard extends StatelessWidget {
  const _WatchQueueCard ({required this.alerts});
  final List<StockAlert> alerts;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final shown = alerts.take(6).toList();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(t.watchQueue, style: const TextStyle(fontSize: 18)),
          Text(t.watchQueueOpen(alerts.length).toUpperCase(),
              style: TextStyle(fontSize: 11, letterSpacing: 1, color: kMuted)),
        ]),
        Divider(color: kMuted, thickness: .5),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text(t.stockCoverageOk, style: TextStyle(color: kMuted))),
          )
        else
          for (var i = 0; i < shown.length; i++) ...[
            _WatchRow(alert: shown[i]),
            if (i < shown.length - 1) Divider(height: 1, color: kLine),
          ],
      ]),
    );
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow ({required this.alert});
  final StockAlert alert;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final code = alert.batch?.displayCode;
    final type = alertTypeLabel(t, alert.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 2, height: 36, color: alertPriorityColor(alert.priority)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.article.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
            Text(code != null ? '$code · $type' : type,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: kLine)),
          child: Text(alertPriorityLabel(t, alert.priority).toUpperCase(),
              style: const TextStyle(fontSize: 10, letterSpacing: 1)),
        ),
      ]),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard ({required this.items});
  final List<ActivityItem> items;

  static String _title(AppLocalizations t, String type) => switch (type) {
    'entry' => t.movementEntry,
    'kitchen_exit' => t.movementExit,
    'loss' => t.movementLoss,
    'deletion' => t.movementDeletion,
    'activation' => t.movementActivation,
    'correction' => t.movementCorrection,
    _ => type,
  };

  static String _time(DateTime time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.transparent), color: Colors.transparent),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(t.recentActivity, style: const TextStyle(fontSize: 18)),
          Text(t.traceability.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1, color: kMuted)),
        ]),
        Divider(
          color: kMuted,
          thickness: .5,
          indent: 0,
          endIndent: 0,
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(t.noRecentActivity, style: const TextStyle(color: kMuted)),
          )
        else
          for (final item in items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_title(t, item.type), style: const TextStyle(fontSize: 14)),
                    Text(item.detail, style: const TextStyle(fontSize: 12, color: kMuted)),
                  ]),
                ),
                Text(_time(item.time), style: const TextStyle(fontSize: 12, color: kMuted)),
              ]),
            ),
            if (item != items.last) const Divider(height: 1, color: kLine),
          ],
      ]),
    );
  }
}

class _ActiveRulesSection extends StatelessWidget {
  const _ActiveRulesSection ({required this.stats});
  final List<CategoryStat> stats;

  /// Web getCategoryRuleLabel(): FEFO strict / multi-lots / J+N / standard.
  static String _ruleLabel(AppLocalizations t, CategoryStat s) => switch (s.mode) {
    'fefo' => t.modeFefoStrict,
    'multi_lots' => t.categoryModeMultiLots,
    _ => (s.autoExpirationDays ?? 0) > 0 ? t.ruleAutoExpiry(s.autoExpirationDays!) : t.categoryModeStandard,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.activeRules, style: const TextStyle(fontSize: 18)),
      Divider(color: kMuted, thickness: .5),
      const SizedBox(height: 12),
      if (stats.isEmpty)
        Text(t.noCategories, style: TextStyle(color: kMuted))
      else
      // Web grid: 2 columns on phones, 3 on tablets, 5 on large screens.
        LayoutBuilder(builder: (context, constraints) {
          final w = constraints.maxWidth;
          return StatStrip(
            columns: w < 640 ? 2 : (w < 1024 ? 3 : 5),
            cells: [
              for (final s in stats)
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(_ruleLabel(t, s).toUpperCase(),
                      style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
                  const SizedBox(height: 8),
                  Text(s.articleCount.toString(), style: const TextStyle(fontSize: 20)),
                ]),
            ],
          );
        }),
    ]);
  }
}
