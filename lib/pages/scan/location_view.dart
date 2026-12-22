import 'package:economat/api/models/stock_models.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web StorageLocationView: what a fridge or shelf holds, the lot to use first
/// on top. Read only: an exit is recorded by scanning the lot itself.
class LocationView extends StatelessWidget {
  const LocationView({super.key, required this.result, required this.onClose});
  final ScannedLocation result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final entries = result.contents;
    final expired = entries.where((e) => e.expired).length;
    final soon = entries.where((e) => !e.expired && e.daysLeft != null && e.daysLeft! <= 3).length;
    final portions = entries.fold(0, (sum, e) => sum + e.quantity);

    String when(LocationEntry e) => e.expired
        ? t.expiredWord
        : e.daysLeft == null ? '' : e.daysLeft == 0 ? t.expiresToday : t.expiresInDays(e.daysLeft!);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHeader(
        eyebrow: t.locationEyebrow,
        title: result.location.name,
        subtitle: '${result.location.code} · ${t.readOnlySuffix}',
        trailing: SizedBox.square(
          dimension: 42,
          child: SquareIconButton(icon: Icons.close, iconSize: 16, tooltip: t.closeLabel, onTap: onClose),
        ),
      ),
      const SizedBox(height: 24),
      MetricBand(columns: 3, cells: [
        (label: t.lotsCount, value: '${entries.length}', danger: false),
        (label: t.portionsCount, value: '$portions', danger: false),
        (label: t.toWatch, value: '${expired + soon}', danger: false),
      ]),
      if (expired > 0) ...[
        const SizedBox(height: 24),
        Container(
          color: kInk,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Icon(Icons.error_outline, size: 16, color: kOnInk),
            const SizedBox(width: 12),
            Expanded(child: Text(t.expiredLotsHere(expired), style: TextStyle(fontSize: 13.4, color: kOnInk))),
          ]),
        ),
      ],
      const SizedBox(height: 24),
      if (entries.isEmpty)
        EmptyState(title: t.emptyLocation, hint: t.emptyLocationHint)
      else
        Container(
          decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
          child: Column(children: [
            for (var i = 0; i < entries.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(border: i == entries.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
                child: Row(children: [
                  SizedBox(
                    width: 24,
                    child: Text('${i + 1}', textAlign: TextAlign.center, style: numericStyle(12.8, color: i == 0 ? kInk : kFaint)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(entries[i].productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
                      Text('${entries[i].code} · ${entries[i].quantity} ${entries[i].unit}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: kMuted)),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(entries[i].expiryDate == null ? '—' : formatDay(context, entries[i].expiryDate!), style: const TextStyle(fontSize: 12.5)),
                    const SizedBox(height: 2),
                    Text(when(entries[i]), style: TextStyle(fontSize: 10.6, color: kMuted)),
                  ]),
                  const SizedBox(width: 12),
                  LotStatusBadge(entries[i].expired ? 'expired' : 'in_service'),
                ]),
              ),
          ]),
        ),
    ]);
  }
}