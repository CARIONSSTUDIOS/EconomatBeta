import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/components/labels/label_printing.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Web StorageLocationsPanel: each location with its QR to print, a new one,
/// and where each product is put away. kovo adds editing a location.
class LocationsSection extends StatefulWidget {
  const LocationsSection({super.key, required this.canManage, required this.canPlace});

  /// `manage_categories`: create, edit, delete.
  final bool canManage;

  /// `edit_stock` or `edit_thresholds`: put products away.
  final bool canPlace;

  @override
  State<LocationsSection> createState() => _LocationsSectionState();
}

class _LocationsSectionState extends State<LocationsSection> {
  List<StorageLocation>? locations;
  List<Article> products = const [];
  Object? loadError;

  final name = TextEditingController();
  final code = TextEditingController();
  int? editingId;
  bool busy = false;
  String? message;
  bool isError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([ApiService.getLocations(), ApiService.getArticles()]);
      if (!mounted) return;
      setState(() {
        locations = results[0] as List<StorageLocation>;
        products = results[1] as List<Article>;
        loadError = null;
      });
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  Future<bool> _run(Future<void> Function() action, [String? done]) async {
    final t = AppLocalizations.of(context)!;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
      await _load();
      notifyDataChanged();
      if (mounted) {
        setState(() {
          message = done;
          isError = false;
        });
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          message = t.apiError(e);
          isError = true;
        });
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Web: codes are upper case and start with ZN-, so a location is never
  /// mistaken for a lot.
  static String _code(String typed) {
    final text = typed.trim().toUpperCase();
    if (text.isEmpty) return '';
    return text.startsWith('ZN-') ? text : 'ZN-$text';
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context)!;
    final id = editingId;
    final saved = await _run(
      () => ApiService.saveLocation(id: id, name: name.text, code: _code(code.text)),
      id == null ? t.locationCreated : t.locationSaved,
    );
    if (saved && mounted) _resetForm();
  }

  void _resetForm() => setState(() {
    editingId = null;
    name.clear();
    code.clear();
  });

  Future<void> _delete(StorageLocation location) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await confirmDialog(context,
        title: t.deleteLocationTitle, message: t.deleteLocationMessage(location.name), confirmLabel: t.genericDelete);
    if (!confirmed || !mounted) return;
    if (await _run(() => ApiService.deleteLocation(location.id)) && editingId == location.id) _resetForm();
  }

  Future<void> _print(StorageLocation location) async {
    final t = AppLocalizations.of(context)!;
    try {
      await printPdf(
        () => locationPdf(
          restaurant: restaurantNotifier.value?.name ?? '', name: location.name, code: location.code, qr: location.qr, t: t,
        ),
        location.code,
      );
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
    final list = locations;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.locationsSection),
      const SizedBox(height: 8),
      Text(t.locationsHint, style: TextStyle(fontSize: 12.5, height: 1.6, color: kMuted)),
      const SizedBox(height: 12),
      if (list == null)
        loadError == null
            ? Padding(padding: const EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: kInk)))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FormMessage(t.apiError(loadError!), isError: true),
                const SizedBox(height: 8),
                OutlinedButton(style: hoverFillStyle(), onPressed: _load, child: Text(t.retry.toUpperCase())),
              ])
      else ...[
        if (list.isEmpty) Text(t.noLocationYet, style: TextStyle(fontSize: 13, color: kMuted)),
        for (final location in list) ...[
          _LocationCard(
            location: location,
            products: products.where((a) => a.storageLocationId == location.id).toList(),
            onPrint: () => _print(location),
            onEdit: widget.canManage
                ? () => setState(() {
                    editingId = location.id;
                    name.text = location.name;
                    code.text = location.code;
                  })
                : null,
            onDelete: widget.canManage && !busy ? () => _delete(location) : null,
          ),
          const SizedBox(height: 12),
        ],
        if (widget.canManage) _form(t),
        if (widget.canPlace && list.isNotEmpty && products.isNotEmpty) ...[
          const SizedBox(height: 12),
          _placement(t, list),
        ],
      ],
      if (message != null) ...[const SizedBox(height: 8), FormMessage(message!, isError: isError)],
    ]);
  }

  Widget _form(AppLocalizations t) => WebCard(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(editingId == null ? t.newLocation : t.editLocation),
      const SizedBox(height: 12),
      FieldGrid(minWidth: 150, children: [
        LabeledField(
          label: t.locationName,
          child: TextField(
            controller: name,
            onChanged: (_) => setState(() {}),
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            style: const TextStyle(fontSize: 14.4),
            decoration: InputDecoration(hintText: t.locationNameHint),
          ),
        ),
        LabeledField(
          label: t.locationCode,
          child: TextField(
            controller: code,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')), LengthLimitingTextInputFormatter(37)],
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 14.4),
            decoration: const InputDecoration(hintText: 'ZN-FRIGO2', helperText: 'ZN-'),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
        if (editingId != null)
          TextButton(style: ghostButtonStyle(), onPressed: _resetForm, child: Text(t.cancel.toUpperCase())),
        ElevatedButton.icon(
          style: solidButtonStyle(),
          onPressed: busy || name.text.trim().isEmpty ? null : _save,
          icon: Icon(editingId == null ? Icons.add : Icons.save_outlined, size: 14),
          label: Text((editingId == null ? t.create : t.save).toUpperCase()),
        ),
      ]),
    ]),
  );

  Widget _placement(AppLocalizations t, List<StorageLocation> list) => WebCard(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.placeProducts),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 256),
        child: ListView.builder(
          shrinkWrap: true,
          primary: false,
          itemCount: products.length,
          itemBuilder: (context, i) {
            final product = products[i];
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(border: i == products.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
              child: Row(children: [
                Expanded(child: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.8))),
                const SizedBox(width: 12),
                SizedBox(
                  width: 170,
                  child: MenuSelect<int>(
                    key: ValueKey('place-${product.id}'),
                    enabled: !busy,
                    value: product.storageLocationId ?? 0,
                    options: [(value: 0, label: t.notPlaced), for (final l in list) (value: l.id, label: l.name)],
                    onChanged: (v) => _run(() => ApiService.updateArticle(product.id, {'storage_location': v == 0 ? null : v})),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    ]),
  );
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.location, required this.products, required this.onPrint, this.onEdit, this.onDelete});
  final StorageLocation location;
  final List<Article> products;
  final VoidCallback onPrint;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lots = products.fold(0, (sum, a) => sum + a.openLots);
    final muted = TextStyle(fontSize: 11.5, color: kMuted);
    return WebCard(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
              child: QrImageView(data: location.qr, errorCorrectionLevel: QrErrorCorrectLevel.Q, padding: EdgeInsets.zero),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(location.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.2)),
                  const SizedBox(height: 2),
                  Text(location.code, style: muted),
                  const SizedBox(height: 4),
                  Text(t.locationCounts(products.length, lots), style: muted),
                ]),
              ),
            ),
          ]),
          Row(mainAxisSize: MainAxisSize.min, children: [
            SquareIconButton(icon: Icons.print_outlined, size: 40, iconSize: 15, tooltip: t.printLocationQr, onTap: onPrint),
            if (onEdit != null) ...[
              const SizedBox(width: 4),
              SquareIconButton(icon: Icons.edit_outlined, size: 40, iconSize: 15, tooltip: t.editLocation, onTap: onEdit),
            ],
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              SquareIconButton(icon: Icons.delete_outline, size: 40, iconSize: 15, tooltip: t.genericDelete, onTap: onDelete),
            ],
          ]),
        ],
      ),
    );
  }
}