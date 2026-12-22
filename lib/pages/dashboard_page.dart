import 'dart:async';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage ({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

/// Categories and products: for the "active rules" counts and the units. They
/// change rarely, so they aren't downloaded again at every refresh.
typedef _Catalog = ({DateTime day, List<CategoryRules> categories, List<Article> articles});

class _DashboardPageState extends State<DashboardPage> {
  static const _refreshEvery = Duration(seconds: 25);

  DashboardData? data;
  Object? error;
  bool isLoading = true;
  bool _inFlight = false;
  bool _catalogOutdated = true;
  _Catalog? _catalog;
  Timer? _refreshTimer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _load();
    _startPolling();
    dataChangedNotifier.addListener(_onDataChanged);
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
    dataChangedNotifier.removeListener(_onDataChanged);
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

  void _onDataChanged() {
    _catalogOutdated = true;
    _load(silent: true);
  }

  Future<void> _refresh() async {
    _catalogOutdated = true;
    if (_refreshTimer == null) _startPolling();
    await _load();
  }

  /// A part the account may not see (its rights changed meanwhile) is left
  /// out instead of failing the whole screen.
  static Future<T?> _ifAllowed<T>(bool allowed, Future<T> Function() load) async {
    if (!allowed) return null;
    try {
      return await load();
    } on ApiException catch (e) {
      if (e.error == ApiError.notAllowed) return null;
      rethrow;
    }
  }

  Future<_Catalog> _loadCatalog(DateTime day) async {
    final results = await Future.wait<Object>([ApiService.getCategories(), ApiService.getArticles()]);
    return (day: day, categories: results[0] as List<CategoryRules>, articles: results[1] as List<Article>);
  }

  Future<void> _load({bool silent = false}) async {
    final user = sessionController.value?.user;
    if (user == null || _inFlight) return;
    _inFlight = true;

    if (!silent) setState(() => isLoading = true);

    try {
      // The summary first: it says which day it is for the restaurant.
      final summary = await ApiService.getSummary();
      final history = user.hasAnyPermission(const ['view_history']);
      var catalog = _catalog;
      final reload = _catalogOutdated || catalog == null || catalog.day != summary.today ||
          catalog.articles.length != summary.products;
      _catalogOutdated = false;

      final results = await Future.wait<Object?>([
        ApiService.getAlerts(),
        _ifAllowed(history, () => ApiService.getRecentMovements(6)),
        _ifAllowed(history, () => ApiService.getExitsOn(summary.today)),
        _ifAllowed(user.hasAnyPermission(const ['validate_deliveries']), () => ApiService.getDeliveriesOn(summary.today)),
        _ifAllowed(user.isAdmin, ApiService.getPendingAccountsCount),
        reload ? _loadCatalog(summary.today) : Future.value(catalog),
      ]);
      final alerts = results[0] as List<StockAlert>;
      final pending = results[4] as int? ?? 0;
      catalog = results[5] as _Catalog;
      _catalog = catalog;

      // The product of the most urgent alert, with its current quantity.
      Article? priority;
      final top = DashboardData.priorityOf(alerts);
      if (top != null) {
        priority = summary.needsAttention.where((a) => a.id == top.articleId).firstOrNull;
        try {
          priority ??= await ApiService.getArticle(top.articleId);
        } on ApiException catch (e) {
          if (e.error != ApiError.notFound) rethrow;
        }
      }

      if (!mounted || sessionController.value == null) return;
      pendingAccountsNotifier.value = pending; // -> top-bar badge stays current
      alertsNotifier.value = alerts; // -> bell badge
      setState(() {
        data = DashboardData.build(
          user: user,
          summary: summary,
          alerts: alerts,
          categories: catalog!.categories,
          articles: catalog.articles,
          recent: results[1] as List<MovementItem>?,
          exits: results[2] as List<MovementItem>?,
          deliveries: results[3] as List<DeliveryItem>?,
          pendingAccounts: pending,
          priorityArticle: priority,
        );
        error = null;
        isLoading = false;
      });
    } catch (e, st) {
      _catalogOutdated = true;
      debugPrint('DASHBOARD ERROR: $e\n$st');
      // A suspended or closed restaurant: say so, and stop asking.
      if (e is ApiException &&
          (e.error == ApiError.restaurantSuspended || e.error == ApiError.restaurantClosed)) {
        _stopPolling();
        data = null;
      }
      if (!mounted) return;
      setState(() { error = e; isLoading = false; });
    } finally {
      _inFlight = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    // Dual screen: a centered message would sit on the hinge -> left screen.
    final hinge = verticalHinge(context);
    Widget onScreen(Widget child) =>
        hinge == null ? child : Row(children: [SizedBox(width: hinge.left, child: child), const Spacer()]);

    if (isLoading && data == null) {
      return onScreen(Center(child: CircularProgressIndicator(color: kInk)));
    }
    if (data == null) {
      return onScreen(Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.apiError(error ?? const ApiException(ApiError.unknown)), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _refresh, child: Text(t.retry.toUpperCase())),
          ]),
        ),
      ));
    }

    final d = data!;
    const sectionGap = SizedBox(height: 48); // web flex-col gap-12

    // One scrollable column of sections; [width] = the space it gets (the
    // breakpoints below are the web's, measured on that width).
    Widget column(double width, List<Widget> Function(double width) sections) {
      // Web .app-shell: same margins as the other pages.
      final side = pageSidePadding(width);
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(side, 28, side, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kPageMaxWidth - 128),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: sections(width)),
          ),
        ),
      );
    }

    List<Widget> summary(double w) => [
      _DashboardHeader(data: d),
      sectionGap,
      _KpiGrid(data: d, columns: w >= 768 ? 4 : 2), // web md:grid-cols-4
      if (d.priorityAlert != null && d.priorityArticle != null) ...[
        sectionGap,
        _OperationalPriorityCard(alert: d.priorityAlert!, article: d.priorityArticle!),
      ],
    ];

    final activity = d.recentActivity;
    List<Widget> details(double w) => [
      // Web lg:grid-cols-2 with gap-10. No history right: the queue alone.
      if (activity == null)
        _WatchQueueCard(alerts: d.alerts)
      else if (w >= 1024)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _WatchQueueCard(alerts: d.alerts)),
          const SizedBox(width: 40),
          Expanded(child: _RecentActivityCard(items: activity)),
        ])
      else
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _WatchQueueCard(alerts: d.alerts),
          sectionGap,
          _RecentActivityCard(items: activity),
        ]),
      if (d.categoryStats.isNotEmpty) ...[
        sectionGap,
        _ActiveRulesSection(stats: d.categoryStats),
      ],
    ];

    return RefreshIndicator(
      onRefresh: _refresh,
      color: kInk,
      child: LayoutBuilder(builder: (context, constraints) {
        final w = constraints.maxWidth;
        // Dual screen: summary on the left screen, lists on the right one,
        // each scrolling on its own; nothing is drawn under the hinge.
        if (hinge != null && hinge.left < w) {
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(width: hinge.left, child: column(hinge.left, summary)),
            SizedBox(width: hinge.width),
            Expanded(child: column(w - hinge.right, details)),
          ]);
        }
        return column(w, (width) => [...summary(width), sectionGap, ...details(width)]);
      }),
    );
  }
}

/// Web `.view-head`: eyebrow + light title + tagline on the left, the three
/// signals on the right (stacked rows on phones).
class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader ({required this.data});
  final DashboardData data;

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
    // Web .view-title: clamp(2.1rem, 4vw, 3.2rem).
    final titleSize = (MediaQuery.sizeOf(context).width * 0.04).clamp(33.6, 51.2);
    final signals = [
      (t.stockCoverageLabel, _coverageLabel(t, data.stockCoverage)),
      (t.accountsLabel, _accountsLabel(t, data.accountsStatus)),
      (t.scanModeLabel, _scanLabel(t, data.scanMode)),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 640;
      final heading = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 576),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // The restaurant's date, not the device's.
          Eyebrow('${t.dashboardServiceLabel} · ${formatDay(context, data.summary.today)}'),
          const SizedBox(height: 12),
          Text(_dayPart(t), style: displayStyle(titleSize).copyWith(letterSpacing: titleSize * -0.025, height: 1)),
          const SizedBox(height: 16),
          Text(t.dashboardTagline, style: TextStyle(fontSize: 14, height: 1.6, color: kMuted)),
        ]),
      );

      if (narrow) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading,
          const SizedBox(height: 24),
          for (final (label, value) in signals)
            Container(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text(label.toUpperCase(), style: labelStyle(size: 9.6).copyWith(fontWeight: FontWeight.w400))),
                Text(value, style: const TextStyle(fontSize: 14.4)),
              ]),
            ),
        ]);
      }

      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 24,
        runSpacing: 24,
        children: [
          heading,
          Wrap(spacing: 40, runSpacing: 12, children: [
            for (final (label, value) in signals)
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(label.toUpperCase(), style: labelStyle(size: 9.6).copyWith(fontWeight: FontWeight.w400)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 14.4)),
              ]),
          ]),
        ],
      );
    });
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

/// Web metrics band: 4 columns from 768 px, 2 below. A cell about something
/// the account may not see (deliveries, history) shows a stock count instead.
class _KpiGrid extends StatelessWidget {
  const _KpiGrid ({required this.data, required this.columns});
  final DashboardData data;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final summary = data.summary;
    final deliveries = data.deliveries;
    final exits = data.exits;
    return StatStrip(
      columns: columns,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      cells: [
        _KpiContent(value: data.stockAlertCount, label: t.kpiThresholdAlerts, subtitle: t.kpiUrgent(data.urgentAlertCount)),
        deliveries != null
            ? _KpiContent(value: deliveries.length, label: t.kpiTodayDeliveries, subtitle: t.kpiBatchesCreated(data.lotsCreatedToday))
            : _KpiContent(value: summary.expiringToday, label: t.kpiExpiringToday, subtitle: t.kpiExpiringTomorrow(summary.expiringTomorrow)),
        exits != null
            ? _KpiContent(value: exits.length, label: t.kpiTodayExits, subtitle: t.kpiLosses(data.lossesToday))
            : _KpiContent(value: summary.status('expired'), label: t.kpiExpiredProducts, subtitle: t.kpiToHandle),
        exits != null
            ? _KpiContent(value: data.unitsOutToday, label: t.kpiTodayOutbound, subtitle: t.kpiUnitsOut)
            : _KpiContent(value: summary.products, label: t.kpiProducts, subtitle: t.kpiStable(summary.status('stable'))),
      ],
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
      Text(value.toString().padLeft(2, '0'), style: numericStyle(41.6)),
      const SizedBox(height: 12),
      Text(label.toUpperCase(), style: labelStyle(size: 9.9).copyWith(fontWeight: FontWeight.w400)),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(fontSize: 11.5, color: kFaint)),
    ],
  );
}

/// Web "Priorité opérationnelle": the product of the most urgent alert.
/// (The web falls back to the first product when there is no alert; here the
/// card is hidden instead, a "priority" with nothing to do is misleading.)
class _OperationalPriorityCard extends StatelessWidget {
  const _OperationalPriorityCard({required this.alert, required this.article});
  final StockAlert alert;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final expiry = alert.lotExpiry;
    // Web: bar width = quantity / threshold, between 6% and 100%.
    final threshold = article.minThreshold < 1 ? 1 : article.minThreshold;
    final fill = (article.quantity / threshold).clamp(0.06, 1.0).toDouble();
    final large = MediaQuery.sizeOf(context).width >= 640; // web sm:p-9 sm:text-4xl

    return InkWell(
      onTap: () => openTab(AppTab.stock, articleId: article.id),
      child: Container(
      decoration: BoxDecoration(border: Border.all(color: kLine), color: kPaper),
      padding: EdgeInsets.all(large ? 36 : 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: kInk, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Flexible(child: Eyebrow(t.operationalPriority, color: kInk)),
        ]),
        const SizedBox(height: 24),
        Text(article.name, style: displayStyle(large ? 36 : 30)),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560), // web max-w-[58ch]
          child: Text(
            t.priorityDetail(
              alert.lotCode ?? t.toVerify,
              expiry != null ? formatDay(context, expiry) : t.toConfirm,
            ),
            style: TextStyle(fontSize: 14, height: 1.7, color: kMuted),
          ),
        ),
        const SizedBox(height: 24),
        StatStrip(columns: 2, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16), cells: [
          _LabelValue(label: t.remaining, value: '${article.quantity} ${article.unit}'),
          _LabelValue(label: t.threshold, value: '${article.minThreshold} ${article.unit}'),
        ]),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: fill, minHeight: 3, backgroundColor: kLine, color: kInk),
      ]),
      ),
    );
  }
}

class _LabelValue extends StatelessWidget {
  const _LabelValue ({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: labelStyle(size: 9.6).copyWith(fontWeight: FontWeight.w400)),
    const SizedBox(height: 6),
    Text(value, style: numericStyle(20)),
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title: t.watchQueue, trailing: t.watchQueueOpen(alerts.length)),
      const SizedBox(height: 8),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(child: Text(t.stockCoverageOk, style: TextStyle(fontSize: 14, color: kMuted))),
        )
      else
        for (var i = 0; i < shown.length; i++) _WatchRow(alert: shown[i], last: i == shown.length - 1),
    ]);
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow ({required this.alert, required this.last});
  final StockAlert alert;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final code = alert.lotCode;
    final type = alertTypeLabel(t, alert.kind);
    return InkWell(
      onTap: () => openTab(alert.kind == AlertKind.priceChange ? AppTab.inventory : AppTab.stock, articleId: alert.articleId),
      child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: kLine))),
      child: Row(children: [
        Container(width: 2, height: 36, color: alertPriorityColor(alert.priority)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.articleName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.2)),
            const SizedBox(height: 2),
            Text(code != null ? '$code · $type' : type,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kMuted)),
          ]),
        ),
        const SizedBox(width: 16),
        AppChip(alertPriorityLabel(t, alert.priority)),
        if (code != null) ...[
          const SizedBox(width: 8),
          SquareIconButton(
            icon: Icons.center_focus_weak, size: 36, iconSize: 15, tooltip: t.scanLotAction,
            onTap: () => openTab(AppTab.scan, lotCode: code),
          ),
        ],
      ]),
      ),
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
    'correction' => t.movementCorrection,
    _ => type,
  };

  static String _time(BuildContext context, DateTime time) {
    final t = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(time.year, time.month, time.day);
    final label = day == today
        ? t.todayShort
        : day == DateTime(today.year, today.month, today.day - 1)
            ? t.yesterdayShort
            : DateFormat.E(t.localeName).format(time);
    return '$label · ${DateFormat.Hm(t.localeName).format(time)}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title: t.recentActivity, trailing: t.traceability),
      const SizedBox(height: 8),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(child: Text(t.noRecentActivity, style: TextStyle(fontSize: 14, color: kMuted))),
        )
      else
        for (var i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(border: i == items.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_title(t, items[i].type), style: const TextStyle(fontSize: 14.4)),
                  const SizedBox(height: 2),
                  Text(items[i].detail, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.2, color: kMuted)),
                ]),
              ),
              const SizedBox(width: 16),
              Text(_time(context, items[i].time), style: TextStyle(fontSize: 10.2, letterSpacing: 1.4, color: kFaint)),
            ]),
          ),
    ]);
  }
}

class _ActiveRulesSection extends StatelessWidget {
  const _ActiveRulesSection ({required this.stats});
  final List<CategoryStat> stats;

  /// Web getCategoryRuleLabel(): FEFO strict / J+N / standard.
  static String _ruleLabel(AppLocalizations t, CategoryStat s) => switch (s.mode) {
    'fefo' => t.modeFefoStrict,
    _ => (s.autoExpirationDays ?? 0) > 0 ? t.ruleAutoExpiry(s.autoExpirationDays!) : t.categoryModeStandard,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title: t.activeRules),
      const SizedBox(height: 20),
      // Web grid: 2 columns on phones, 3 from 640 px, 5 from 1024 px.
      LayoutBuilder(builder: (context, constraints) {
        final w = constraints.maxWidth;
        return StatStrip(
          columns: w < 640 ? 2 : (w < 1024 ? 3 : 5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          cells: [
            for (final s in stats)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontSize: 15.2)),
                const SizedBox(height: 8),
                Text(_ruleLabel(t, s).toUpperCase(), style: labelStyle(size: 9.9).copyWith(fontWeight: FontWeight.w400, letterSpacing: 1.6)),
                const SizedBox(height: 16),
                Text(s.articleCount.toString(), style: numericStyle(16)),
              ]),
          ],
        );
      }),
    ]);
  }
}