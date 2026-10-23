import 'dart:async';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/session.dart';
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
  DashboardData? data;
  Object? error;
  bool isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _load();
    // Refreshes periodically; also detects if the session has been resumed elsewhere
    // even if the user remains inactive on this screen (see ApiService._send).
    _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final user = sessionController.value?.user;
    if (user == null) return;

    if (!silent) setState(() => isLoading = true);

    try {
      final results = await Future.wait([
        ApiService.getArticles(),
        ApiService.getCategories(),
        ApiService.getBatches(),
        ApiService.getAlerts(),
        ApiService.getMovements(),
        ApiService.getDeliveries(),
      ]);
      final pending = user.isAdmin ? await ApiService.getPendingAccountsCount() : 0;

      if (!mounted) return;
      setState(() {
        data = DashboardData.build(
          user: user,
          articles: results[0] as List<Article>,
          categories: results[1] as List<Category>,
          batches: results[2] as List<Batch>,
          alerts: results[3] as List<AlertItem>,
          movements: results[4] as List<MovementItem>,
          deliveries: results[5] as List<DeliveryItem>,
          pendingAccounts: pending,
        );
        error = null;
        isLoading = false;
      });
    } catch (e, st) {
      debugPrint('DASHBOARD ERROR: $e\n$st');
      if (!mounted) return;
      setState(() { error = e; isLoading = false; });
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
                _OperationalPriorityCard(item: d.topPriority!),
                const SizedBox(height: 24),
              ],
              wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _WatchQueueCard(items: d.watchQueue)),
                const SizedBox(width: 24),
                Expanded(child: _RecentActivityCard(items: d.recentActivity)),
                  ])
                : Column(children: [
                    _WatchQueueCard(items: d.watchQueue),
                    const SizedBox(height: 24),
                    _RecentActivityCard(items: d.recentActivity),
                  ]),
              const SizedBox(height: 24),
              _ActiveRulesSection(stats: d.categoryStats, wide: wide),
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
          value: data.thresholdAlertCount,
          label: t.kpiThresholdAlerts,
          subtitle: t.kpiUrgent(data.urgentThresholdCount)
        ),
        _KpiContent(
            value: data.deliveriesToday,
            label: t.kpiTodayDeliveries,
            subtitle: t.kpiUrgent(data.batchesToday)
        ),
        _KpiContent(
            value: data.scansToday,
            label: t.kpiTodayScans,
            subtitle: t.kpiUrgent(data.scansToday)
        ),
        _KpiContent(
            value: data.outboundUnitsToday, label: t.kpiTodayOutbound, subtitle: t.kpiUnitsOut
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

class _OperationalPriorityCard extends StatelessWidget {
  const _OperationalPriorityCard({required this.item});
  final WatchItem item;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine), color: Colors.white),
      padding: const EdgeInsets.all(28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 6, height: 6, decoration: const BoxDecoration(color: kInk, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(t.operationalPriority.toUpperCase(),
              style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kInk, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 16),
        Text(item.articleName, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w300)),
        const SizedBox(height: 12),
        Text(
          item.blocking
              ? t.watchExpiredDetail(item.batchCode, -item.daysLeft)
              : t.watchExpiringDetail(item.batchCode, item.daysLeft),
          style: const TextStyle(fontSize: 15, color: kMuted),
        ),
        const SizedBox(height: 20),
        StatStrip(columns: 2, cells: [
          _LabelValue(label: t.remaining, value: '${item.remaining} ${item.unit}'),
          _LabelValue(label: t.threshold, value: '${item.threshold} ${item.unit}'),
        ]),
        const SizedBox(height: 16),
        ClipRRect(
          child: LinearProgressIndicator(
            value: item.elapsedFraction,
            minHeight: 4,
            backgroundColor: kLine,
            color: kInk,
          ),
        ),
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
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 10)),
  ]);
 }

class _WatchQueueCard extends StatelessWidget {
  const _WatchQueueCard ({required this.items});
  final List<WatchItem> items;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.transparent), color: Colors.transparent),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(t.watchQueue, style: const TextStyle(fontSize: 18)),
          Text(t.watchQueueOpen(items.length).toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 1, color: kMuted)),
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
            child: Text(t.watchQueueEmpty, style: const TextStyle(color: kMuted)),
          )
        else
          for (final item in items) ...[
            _WatchRow(item: item),
            if (item != items.last) const Divider(height: 1, color: kLine),
          ]
      ]),
    );
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow ({required this.item});
  final WatchItem item;
  
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 3, height: 36, color: kInk),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.articleName, style: const TextStyle(fontSize: 15)),
            Text('${item.batchCode} · ${item.blocking ? t.expiredProduct : t.expiringSoon}', style: const TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        if (item.blocking)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: kInk)),
            child: Text(t.blockingTag, style: const TextStyle(fontSize: 10, letterSpacing: 1)),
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
  const _ActiveRulesSection ({required this.stats, required this.wide});
  final List<CategoryStat> stats;
  final bool wide;

  static String _modeLabel(AppLocalizations t, String mode) => switch (mode) {
    'fefo' => t.categoryModeFefo,
    'multi_lots' => t.categoryModeMultiLots,
    _ => t.categoryModeStandard,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.activeRules, style: const TextStyle(fontSize: 18)),
      Divider(
        color: kMuted,
        thickness: .5,
        indent: 0,
        endIndent: 0,
      ),
      const SizedBox(height: 12),
      if (stats.isEmpty)
        Text(t.noCategories, style: const TextStyle(color: kMuted))
      else
        StatStrip(
          cells: [
            for (final s in stats)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 4),
                Text(_modeLabel(t, s.mode).toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
                const SizedBox(height: 8),
                Text(s.articleCount.toString(), style: const TextStyle(fontSize: 20)),
              ]),
          ],
          columns: wide ? 3 : 1,
        ),
    ]);
  }
}