import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// How a status chip is drawn (web globals.css `.chip` + `.status-*`).
enum BadgeTone {
  /// Filled ink: critique, expiré.
  filled,
  /// Ink outline and text: seuil bas, bientôt expiré.
  strong,
  /// Grey text, hollow dot: stable.
  quiet,
  /// Plain chip.
  plain,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.plain, this.dot = true});
  final String label;
  final BadgeTone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final (text, fill, border) = switch (tone) {
      BadgeTone.filled => (kOnInk, kInk, kInk),
      BadgeTone.strong => (kInk, null, kInk),
      BadgeTone.quiet => (kMuted, null, kLineStrong),
      BadgeTone.plain => (kInkSoft, null, kLineStrong),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: fill, border: Border.all(color: border)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone == BadgeTone.quiet ? null : text,
              border: tone == BadgeTone.quiet ? Border.all(color: kMuted) : null,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.6, fontWeight: FontWeight.w600, letterSpacing: 1.7, color: text),
          ),
        ),
      ]),
    );
  }
}

/// A product's status, as the server computes it.
class ProductStatusBadge extends StatelessWidget {
  const ProductStatusBadge(this.status, {super.key});

  /// 'critical' | 'expired' | 'expiring_soon' | 'low_stock' | 'stable'
  final String status;

  @override
  Widget build(BuildContext context) => StatusBadge(
    productStatusLabel(AppLocalizations.of(context)!, status),
    tone: switch (status) {
      'critical' || 'expired' => BadgeTone.filled,
      'expiring_soon' || 'low_stock' => BadgeTone.strong,
      _ => BadgeTone.quiet,
    },
  );
}

/// A lot's status, as the server computes it.
class LotStatusBadge extends StatelessWidget {
  const LotStatusBadge(this.status, {super.key, this.deleted = false});

  /// 'in_service' | 'nearly_used_up' | 'expired' | 'used_up'
  final String status;
  final bool deleted;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return StatusBadge(
      deleted ? t.lotDeleted : lotStatusLabel(t, status),
      dot: false,
      tone: deleted
          ? BadgeTone.plain
          : switch (status) {
              'expired' => BadgeTone.filled,
              'nearly_used_up' => BadgeTone.strong,
              'in_service' => BadgeTone.quiet,
              _ => BadgeTone.plain,
            },
    );
  }
}

/// The order the web lists statuses in: the most urgent first.
const kProductStatusOrder = {'critical': 0, 'expired': 1, 'expiring_soon': 2, 'low_stock': 3, 'stable': 4};

String productStatusLabel(AppLocalizations t, String status) => switch (status) {
  'critical' => t.statusCritical,
  'expired' => t.statusExpired,
  'expiring_soon' => t.statusExpiringSoon,
  'low_stock' => t.statusLowStock,
  _ => t.statusStable,
};

String lotStatusLabel(AppLocalizations t, String status) => switch (status) {
  'nearly_used_up' => t.lotNearlyUsedUp,
  'expired' => t.statusExpired,
  'used_up' => t.lotUsedUp,
  _ => t.lotInService,
};

/// The colour of a status on the stock gauge.
Color productStatusColor(String status) => switch (status) {
  'critical' => kDanger,
  'expired' => kExpired,
  'expiring_soon' => kSoon,
  'low_stock' => kPending,
  _ => kStable,
};