import 'dart:ui';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';


Future<void> showAlertsPanel(BuildContext context) {

  return showGeneralDialog(
    context: context,
    barrierLabel: 'Alerts',
    barrierColor: Colors.transparent,
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) {
      return Stack(
        children: [
          // Screen blur behind the panel
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 8,
                sigmaY: 8,
              ),
              child: Container(
                color: Colors.black.withValues(alpha: 0.15),
              ),
            ),
          ),
          const _AlertsPanel(),
        ],
      );
    },
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOut,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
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
  List<ActionItem>? items;
  Object? error;
  bool isLoading = true;
  ActionSeverity? filter;
  
  @override
  void initState() {
    super.initState();
    _load();
  }
  
  Future<void> _load() async {
    setState(() => isLoading = true);
    try {
      final results = await Future.wait([ApiService.getArticles(), ApiService.getBatches()]);
      if (!mounted) return;
      setState(() {
        items = buildActionItems(articles: results[0] as List<Article>, batches: results[1] as List<Batch>);
        error = null;
        isLoading = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 700;
      return Stack(children: [
        // Clickable opaque background: tapping here closes the panel.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        // The panel, painted on top: a tap on it is intercepted here
        // and therefore never reaches the underlying GestureDetector.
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

  Widget _buildContent(BuildContext content) {
    return LayoutBuilder(builder: (context, constraints) {
      final heigh = constraints.maxHeight >= 600;
      final t = AppLocalizations.of(context)!;

      if (isLoading && items == null) {
        if (heigh) {
          return const Center(child: CircularProgressIndicator());
        } else {
          return const Column(children: [_Header(), Expanded(child: Center(child: CircularProgressIndicator()))]);
        }
      }
      if (error != null && items == null) {
        if (heigh) {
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
        } else {
          return Column(children: [
            const _Header(),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(t.apiError(error!), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: _load, child: Text(t.retry)),
                  ]),
                ),
              ),
            ),
          ]);
        }
      }

      final all = items!;
      final blocking = all.where((i) => i.severity == ActionSeverity.blocking).toList();
      final urgent = all.where((i) => i.severity == ActionSeverity.urgent).toList();
      final attention = all.where((i) => i.severity == ActionSeverity.attention).toList();
      final filtered = switch (filter) {
        ActionSeverity.blocking => blocking,
        ActionSeverity.urgent => urgent,
        ActionSeverity.attention => attention,
        null => all,
      };

      if (heigh) {
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.alertsEyebrow.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)),
                  const SizedBox(height: 4),
                  Text(t.actionQueue, style: const TextStyle(fontSize: 22)),
                ]),
              ),
              _CloseButton(onTap: () => Navigator.of(context).pop()),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: _ActionCounters(blocking: blocking.length, urgent: urgent.length, attention: attention.length, selected: filter, onSelected: (v) => setState(() => filter = v)),
          ),
          if (all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: _NextActionCard(item: all.first),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: _FilterTabs(
              allCount: all.length,
              blockingCount: blocking.length,
              urgentCount: urgent.length,
              attentionCount: urgent.length,
              selected: filter,
              onSelected: (v) => setState(() => filter = v),
            ),
          ),
          const Divider(height: 17, color: kLine),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(t.noAlerts, style: const TextStyle(color: kMuted)))
                : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1, color: kLine),
              itemBuilder: (_, i) => _ActionRow(item: filtered[i]),
            ),
          ),
        ]);
      } else {
        return Column(children: [
          const _Header(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: _ActionCounters(
                    blocking: blocking.length,
                    urgent: urgent.length,
                    attention: attention.length,
                    selected: filter,
                    onSelected: (v) => setState(() => filter = v
                  )),
                ),
                if (all.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: _NextActionCard(item: all.first),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: _FilterTabs(
                    allCount: all.length,
                    blockingCount: blocking.length,
                    urgentCount: urgent.length,
                    attentionCount: urgent.length,
                    selected: filter,
                    onSelected: (v) => setState(() => filter = v),
                  ),
                ),
                const Padding(padding: EdgeInsets.only(top: 17), child: Divider(height: 1, color: kLine)),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: Text(t.noAlerts, style: const TextStyle(color: kMuted))),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(children: [
                      for (final item in filtered) ...[
                        _ActionRow(item: item),
                        if (item != filtered.last) const Divider(height: 1, color: kLine),
                      ],
                    ]),
                  ),
              ]),
            ),
          ),
        ]);
      }
    });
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
            Text(t.alertsEyebrow.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)),
            const SizedBox(height: 4),
            Text(t.actionQueue, style: const TextStyle(fontSize: 22)),
          ]),
        ),
        _CloseButton(onTap: () => Navigator.of(context).pop()),
      ]),
    );
  }
}

class _ActionCounters extends StatelessWidget {
  const _ActionCounters({required this.blocking, required this.urgent, required this.attention, required this.selected, required this.onSelected});
  final int blocking;
  final int urgent;
  final int attention;
  final ActionSeverity? selected;
  final ValueChanged<ActionSeverity?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return IntrinsicHeight(
      child: Row(children: [
        Expanded(child: _cell(ActionSeverity.blocking, blocking, t.tabBlocking)),
        const SizedBox(width: 1),
        Expanded(child: _cell(ActionSeverity.urgent, urgent, t.tabUrgent)),
        const SizedBox(width: 1),
        Expanded(child: _cell(ActionSeverity.attention, attention, t.kpiToWatch)),
      ]),
    );
  }

  Widget _cell(ActionSeverity severity, int value, String label) {
    final dark = selected == severity;
    return InkWell(
      onTap: () => onSelected(dark ? null : severity),
      child: Container(
        color: dark ? kInk : const Color(0xFFF4F4F2),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value.toString(), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w200, color: dark ? Colors.white : kInk)),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: dark ? Colors.white70 : kMuted)),
        ]),
      ),
    );
  }
}

String _tagLabel(AppLocalizations t, String kind) => switch(kind) {
  'expired' => t.expiredProduct,
  'expiring' => t.expiringSoon,
  'outOfStock' => t.outOfStockTag,
  _ => t.lowStockTag,
};

String _formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class _NextActionCard extends StatelessWidget {
  const _NextActionCard ({required this.item});
  final ActionItem item;

  static String _detail(AppLocalizations t, ActionItem i) => switch (i.kind) {
    'expired' => t.watchExpiredDetail(i.batchCode ?? '', -(i.daysLeft ?? 0)),
    'expiring' => t.watchExpiringDetail(i.batchCode ?? '', i.daysLeft ?? 0),
    'outOfStock' => t.outOfStockDetail(i.articleName),
    _ => t.lowStockDetail(i.articleName, i.remaining ?? 0, i.unit),
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.nextAction.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
        const SizedBox(height: 8),
        Text(item.articleName, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 8),
        Text(_detail(t, item), style: const TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: kInk)),
            child: Text(_tagLabel(t, item.kind).toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1)),
          ),
          if (item.remaining != null)
            Text('${item.remaining} ${item.unit} ${t.remaining.toLowerCase()}', style: const TextStyle(fontSize: 12, color: kMuted)),
          if (item.expiryDate != null)
            Text('${t.expiryShort} ${_formatDate(item.expiryDate!)}', style: const TextStyle(fontSize: 12, color: kMuted)),
          if (item.threshold != null)
            Text('${t.threshold} : ${item.threshold} ${item.unit}', style: const TextStyle(fontSize: 12, color: kMuted)),
        ]),
      ]),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs ({
    required this.allCount, required this.blockingCount, required this.urgentCount,
    required this.attentionCount, required this.selected, required this.onSelected,
  });
  final int allCount;
  final int blockingCount;
  final int urgentCount;
  final int attentionCount;
  final ActionSeverity? selected;
  final ValueChanged<ActionSeverity?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final selectedCount = switch (selected) {
      ActionSeverity.blocking => blockingCount,
      ActionSeverity.urgent => urgentCount,
      ActionSeverity.attention => attentionCount,
      null => allCount,
    };
    return Row(children: [
      Expanded(
        child: Wrap(spacing: 20, children: [
          _tab(t.allTab, selected == null, () => onSelected(null)),
          _tab(t.tabBlocking, selected == ActionSeverity.blocking, () => onSelected(ActionSeverity.blocking)),
          _tab(t.tabUrgent, selected == ActionSeverity.urgent, () => onSelected(ActionSeverity.urgent)),
          _tab(t.tabAttention, selected == ActionSeverity.attention, () => onSelected(ActionSeverity.attention)),
        ]),
      ),
      Text(selectedCount.toString(), style: const TextStyle(fontSize: 12, color: kMuted)),
    ]);
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(label.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: active ? FontWeight.w700 : FontWeight.w400, color: active ? kInk : kMuted)),
    ),
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow ({required this.item});
  final ActionItem item;

  static String _subtitle(AppLocalizations t, ActionItem i) {
    final tag = _tagLabel(t, i.kind);
    return i.batchCode != null ? '${i.batchCode} · $tag' : tag;
  }

  static String _badgeLabel(AppLocalizations t, ActionSeverity s) => switch(s) {
    ActionSeverity.blocking => t.tabBlocking,
    ActionSeverity.urgent => t.tabUrgent,
    ActionSeverity.attention => t.tabAttention,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 3, height: 36, color: item.severity == ActionSeverity.blocking ? kInk : kLine),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.articleName, style: const TextStyle(fontSize: 15)),
            Text(_subtitle(t, item), style: const TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(border: Border.all(color: kLine)),
          child: Text(_badgeLabel(t, item.severity).toUpperCase(), style: const TextStyle(fontSize: 9, letterSpacing: 1, color: kMuted)),
        ),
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
        child: const Icon(Icons.close, size: 18, color: kInk),
      ),
    ),
  );
}