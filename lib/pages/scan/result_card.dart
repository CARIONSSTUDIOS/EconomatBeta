import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/request_key.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/labels/label_format.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/qr_label.dart';
import 'package:economat/components/widgets/quantity_wheel.dart';
import 'package:economat/components/widgets/rows.dart';
import 'package:economat/components/widgets/status_badge.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// The right-hand column: what was read, its label, and what to scan next.
class ScanResultColumn extends StatelessWidget {
  const ScanResultColumn({
    super.key, required this.result, required this.value, required this.categories, required this.suggestions,
    required this.restaurant, required this.onReread, required this.onReadLot,
  });
  final ScanResult? result;
  final String? value;
  final List<CategoryRules> categories;
  final List<Article> suggestions;
  final String restaurant;

  /// Reads the same lot again (after an exit).
  final Future<void> Function() onReread;
  final ValueChanged<String> onReadLot;

  @override
  Widget build(BuildContext context) {
    final current = result;
    final lot = current is ScannedLot ? current : null;
    final category = lot == null ? null : categories.where((c) => c.id == lot.product.categoryId).firstOrNull;
    final label = lot == null
        ? null
        : LabelData(
            restaurant: restaurant,
            productName: lot.product.name,
            categoryLabel: category == null ? null : (category.mode == 'fefo' ? '${category.name} · FEFO' : category.name),
            lotCode: lot.lot.code,
            quantity: '${lot.lot.quantity}',
            expiry: lot.lot.expiryDate,
            receivedAt: lot.lot.receivedAt,
            qrValue: lot.lot.qr,
          );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (lot != null)
        _LotCard(key: ValueKey(lot.lot.id), scanned: lot, label: label!, onReread: onReread, onReadLot: onReadLot)
      else
        _NoLotCard(result: current),
      if (label != null) ...[
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerLeft, child: QrLabel(data: label)),
      ],
      if (current is! ScannedElsewhere) ...[
        const SizedBox(height: 20),
        _Suggestions(products: suggestions),
      ],
    ]);
  }
}

/// Nothing read yet, an unknown code, or another restaurant's label.
class _NoLotCard extends StatelessWidget {
  const _NoLotCard({required this.result});
  final ScanResult? result;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final current = result;
    final (eyebrow, title, code, sentence) = switch (current) {
      ScannedUnknown() => (t.unknownQr, t.unknownQr, current.value, t.qrNotInBase),
      ScannedElsewhere() => (t.otherRestaurantEyebrow, t.unknownQr, current.restaurant, t.otherRestaurantLabel(current.restaurant)),
      _ => (t.resultEyebrow, t.scanTitle, t.noLotSheet, t.scanPrompt),
    };
    return WebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Eyebrow(eyebrow),
        const SizedBox(height: 8),
        Text(title, style: displayStyle(24)),
        const SizedBox(height: 4),
        Text(code, style: TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 20),
        _Decision(text: sentence, blocked: false, warning: current != null),
      ]),
    );
  }
}

/// The web's decision line: grey outline when fine, ink outline for a warning,
/// filled when the exit is blocked.
class _Decision extends StatelessWidget {
  const _Decision({required this.text, required this.blocked, required this.warning, this.detail});
  final String text;
  final bool blocked;
  final bool warning;
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final color = blocked ? kOnInk : (warning ? kInk : kMuted);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: blocked ? kInk : null,
          border: Border.all(color: blocked || warning ? kInk : kLineStrong),
        ),
        child: Row(children: [
          Icon(Icons.error_outline, size: 16, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text, style: TextStyle(fontSize: 13.4, color: color)),
              ?detail,
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A lot that was read: its figures, the server's decision, and the exit.
/// Kovo has two ways out: the kitchen exit (the rules apply), and the loss,
/// which is how an expired lot leaves.
class _LotCard extends StatefulWidget {
  const _LotCard({super.key, required this.scanned, required this.label, required this.onReread, required this.onReadLot});
  final ScannedLot scanned;
  final LabelData label;
  final Future<void> Function() onReread;
  final ValueChanged<String> onReadLot;

  @override
  State<_LotCard> createState() => _LotCardState();
}

class _LotCardState extends State<_LotCard> {
  int quantity = 1;
  bool busy = false;
  String? message;
  bool isError = false;
  final _key = RequestKey();

  Lot get lot => widget.scanned.lot;

  @override
  void didUpdateWidget(_LotCard old) {
    super.didUpdateWidget(old);
    if (quantity > lot.quantity) quantity = lot.quantity < 1 ? 1 : lot.quantity;
    // What was taken is gone: the next exit starts again from 1.
    if (old.scanned.lot.quantity != lot.quantity) quantity = 1;
  }

  String _refusal(AppLocalizations t, String code) => switch (code) {
    'ok' => t.rulesOk,
    'lot_expired' => t.errorLotExpired,
    'lot_used_up' => t.errorLotUsedUp,
    'fefo_earlier_lot' => t.errorFefoEarlierLot,
    'quantity_exceeds_lot' => t.errorQuantityExceedsLot,
    'lot_deleted' => t.lotDeletedRefusal,
    _ => t.actionBlocked,
  };

  Future<void> _record(String type, {String note = ''}) async {
    final t = AppLocalizations.of(context)!;
    final sent = quantity;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await ApiService.recordMovement(
        type: type,
        lotId: lot.id,
        quantity: sent,
        note: note,
        // The same exit sent again is counted once. The lot's quantity is part
        // of it: once an exit shows in it, the next one is a new one.
        key: _key.forSignature('${lot.id} $type $sent ${lot.quantity} $note'),
      );
      _key.done();
      if (!mounted) return;
      setState(() {
        message = type == 'loss' ? t.lossRecorded : t.exitRecorded;
        isError = false;
      });
      notifyDataChanged(); // reads this lot again, among other things
    } catch (e) {
      if (!mounted) return;
      setState(() {
        message = t.apiError(e);
        isError = true;
      });
      // The rules said no: show the lot as it is now.
      if (e is ApiException && e.statusCode == 409) await widget.onReread();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _loss() async {
    final t = AppLocalizations.of(context)!;
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        scrollable: true,
        title: Text(t.lossTitle),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.lossMessage(quantity, widget.scanned.product.unit, widget.scanned.product.name, lot.code)),
          const SizedBox(height: 16),
          LabeledField(label: t.noteLabel, child: TextField(controller: note, maxLength: 255)),
        ]),
        actions: [
          TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(context).pop(false), child: Text(t.cancel.toUpperCase())),
          OutlinedButton(
            style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.recordLoss.toUpperCase()),
          ),
        ],
      ),
    );
    final text = note.text;
    // After the dialog has finished closing.
    WidgetsBinding.instance.addPostFrameCallback((_) => note.dispose());
    if (confirmed == true && mounted) await _record('loss', note: text);
  }

  Future<void> _print() async {
    final t = AppLocalizations.of(context)!;
    try {
      final format = await ApiService.getLabelFormat();
      await printLabels([widget.label], format, t, name: lot.code);
    } catch (_) {
      if (mounted) {
        setState(() {
          message = t.printFailed;
          isError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final product = widget.scanned.product;
    final decision = widget.scanned.decision;
    final canExit = sessionController.value?.user.hasAnyPermission(const ['edit_stock']) ?? false;
    final open = !lot.deleted && lot.quantity > 0;
    final earlier = decision.earlierLot;
    final expiry = lot.expiryDate, received = lot.receivedAt;

    // Web: solid when the exit may happen, a disabled outline otherwise.
    final exit = decision.allowed
        ? ElevatedButton(
            style: solidButtonStyle(),
            onPressed: busy ? null : () => _record('kitchen_exit'),
            child: Text(t.recordExit.toUpperCase()),
          )
        : OutlinedButton(style: hoverFillStyle(), onPressed: null, child: Text(t.actionBlocked.toUpperCase()));
    final loss = OutlinedButton(
      style: hoverFillStyle(),
      onPressed: busy || !open ? null : _loss,
      child: Text(t.recordLoss.toUpperCase()),
    );
    final record = OutlinedButton.icon(
      style: hoverFillStyle(),
      onPressed: () => openTab(AppTab.stock, articleId: product.id),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.north_east, size: 14),
      label: Text(t.productRecord.toUpperCase()),
    );
    final print = OutlinedButton.icon(
      style: hoverFillStyle(),
      onPressed: _print,
      icon: const Icon(Icons.print_outlined, size: 14),
      label: Text(t.labelAction.toUpperCase()),
    );

    return WebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Eyebrow(t.resultEyebrow),
              const SizedBox(height: 8),
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: displayStyle(24)),
              const SizedBox(height: 4),
              Text(lot.code, style: TextStyle(fontSize: 13, letterSpacing: 0.6, color: kMuted)),
              const SizedBox(height: 4),
              Text(
                '${t.receivedShort} ${received == null ? '—' : formatDay(context, received)} · '
                '${t.expiryShort} ${expiry == null ? '—' : formatDay(context, expiry)}',
                style: TextStyle(fontSize: 12.5, color: kMuted),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            LotStatusBadge(lot.status, deleted: lot.deleted),
            const SizedBox(height: 8),
            Container(
              width: 86,
              height: 86,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
              child: QrImageView(data: lot.qr, padding: EdgeInsets.zero),
            ),
          ]),
        ]),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Text('${lot.quantity}', style: numericStyle(38.4)),
          const SizedBox(width: 12),
          Expanded(
            child: Text('${t.portionsOf(lot.initialQuantity)} (${product.unit})', style: TextStyle(fontSize: 14, color: kMuted)),
          ),
          const SizedBox(width: 8),
          ProductStatusBadge(product.status),
        ]),
        const SizedBox(height: 12),
        SizedBox(height: 3, child: QuantityBar(lot.quantity / (lot.initialQuantity < 1 ? 1 : lot.initialQuantity))),
        const SizedBox(height: 20),
        _Decision(
          text: _refusal(t, decision.code),
          blocked: !decision.allowed,
          warning: false,
          detail: earlier == null
              ? null
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 6),
                  Text(
                    t.earlierLotFirst(earlier.code, earlier.expiryDate == null ? '—' : formatDay(context, earlier.expiryDate!)),
                    style: TextStyle(fontSize: 12.5, color: kOnInk.withValues(alpha: 0.8)),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: hoverFillStyle(borderColor: kOnInk, textColor: kOnInk, hoverColor: kOnInk).copyWith(
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed) ? kInk : kOnInk,
                      ),
                    ),
                    onPressed: () => widget.onReadLot(earlier.code),
                    child: Text(t.readThisLot.toUpperCase()),
                  ),
                ]),
        ),
        const SizedBox(height: 20),
        if (canExit && open) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: QuantityWheel(value: quantity, max: lot.quantity, label: t.portionsToRemove, onChanged: (v) => setState(() => quantity = v)),
          ),
          const SizedBox(height: 12),
        ],
        LayoutBuilder(builder: (context, constraints) {
          final buttons = [if (canExit) loss, record, print];
          if (constraints.maxWidth >= 520 || !canExit) {
            return Row(children: [
              if (canExit) Expanded(child: exit),
              for (var i = 0; i < buttons.length; i++) ...[
                if (canExit || i > 0) const SizedBox(width: 8),
                if (canExit) buttons[i] else Expanded(child: buttons[i]),
              ],
            ]);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            exit,
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: buttons),
          ]);
        }),
        if (message != null) ...[const SizedBox(height: 12), FormMessage(message!, isError: isError)],
      ]),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.products});
  final List<Article> products;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return WebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Eyebrow(t.scanNext),
        const SizedBox(height: 12),
        if (products.isEmpty)
          Text(t.allUnderControl, style: TextStyle(fontSize: 13, color: kMuted))
        else
          for (var i = 0; i < products.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: i == products.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(products[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.8)),
                    Text('${products[i].quantity} ${products[i].unit}', style: TextStyle(fontSize: 11.5, color: kMuted)),
                  ]),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: ProductStatusBadge(products[i].status)),
                const SizedBox(width: 8),
                TextButton(
                  style: ghostButtonStyle(),
                  onPressed: () => openTab(AppTab.stock, articleId: products[i].id),
                  child: Text(t.viewAction.toUpperCase()),
                ),
              ]),
            ),
      ]),
    );
  }
}