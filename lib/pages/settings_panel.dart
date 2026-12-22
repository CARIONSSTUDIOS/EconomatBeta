import 'dart:async';
import 'dart:math' as math;

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/backup_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/theme_mode_controller.dart';
import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/components/widgets/side_panel.dart';
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/pages/settings/admin_sections.dart';
import 'package:economat/pages/settings/label_format_section.dart';
import 'package:economat/pages/settings/locations_section.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Web: SettingsPanel uses the wide panel.
Future<void> showSettingsPanel(BuildContext context) =>
    showSidePanel(context, label: 'Settings', wide: true, builder: (_) => const _SettingsPanel());

// ===========================================================================
// Panel
// ===========================================================================

class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel();
  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  List<CategoryRules>? categories;
  int? selectedCategoryId;
  Object? categoriesError;
  bool isLoadingCategories = true;

  /// null = check in progress
  bool? serverReachable;

  /// Incremented after a database reset: sections keyed on it
  /// (supplier book) are rebuilt from scratch and reload their data.
  int dataGeneration = 0;

  @override
  void initState() {
    super.initState();
    _checkServer();
    _loadCategories();
  }

  Future<void> _checkServer() async {
    setState(() => serverReachable = null);
    try {
      await ApiService.checkConnection();
      if (mounted) setState(() => serverReachable = true);
    } catch (_) {
      if (mounted) setState(() => serverReachable = false);
    }
  }

  Future<void> _loadCategories({int? select}) async {
    setState(() {
      isLoadingCategories = true;
      categoriesError = null;
    });
    try {
      final list = await ApiService.getCategories();
      if (!mounted) return;
      final wanted = select ?? selectedCategoryId;
      setState(() {
        categories = list;
        selectedCategoryId = list.any((c) => c.id == wanted) ? wanted : (list.isEmpty ? null : list.first.id);
        isLoadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        categoriesError = e;
        isLoadingCategories = false;
      });
    }
  }

  void _onCategorySaved(CategoryRules updated) {
    setState(() => categories = [for (final c in categories!) c.id == updated.id ? updated : c]);
  }

  /// After a reset or a data restore, everything shown here is outdated.
  void _onDataReplaced() {
    setState(() => dataGeneration++);
    _loadCategories();
  }

  int _countMode(String mode) => categories?.where((c) => c.mode == mode).length ?? 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SidePanel(
      eyebrow: t.settings,
      title: t.settingsTitle,
      // Two-column layouts are decided on the panel's real width.
      child: LayoutBuilder(builder: (context, constraints) => _buildContent(context, constraints.maxWidth >= 600)),
    );
  }

  Widget _buildContent(BuildContext context, bool wide) {
    final t = AppLocalizations.of(context)!;
    final user = sessionController.value?.user;
    if (user == null) return const SizedBox.shrink();

    // Same rights as the server-side checks (suppliers & categories views).
    // Backups, restaurant settings and the reset are for admins only.
    final canSeeSuppliers = user.hasAnyPermission(const ['validate_deliveries', 'view_prices']);
    final canEditSuppliers = user.hasAnyPermission(const ['validate_deliveries']);
    final canCategories = user.hasAnyPermission(const ['manage_categories', 'edit_thresholds']);
    final canLocations = user.hasAnyPermission(const ['manage_categories']);
    final canPlace = user.hasAnyPermission(const ['edit_stock', 'edit_thresholds']);

    return SingleChildScrollView(
      padding: SidePanel.bodyPadding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _SectionLabel(t.appearanceSection),
        const _AppearanceSelector(),

        const _Gap(),
        _SectionLabel(t.serverSection),
        _ServerCard(reachable: serverReachable, onRetry: _checkServer),
        const SizedBox(height: 16),
        // Web: always 3 small cells.
        StatStrip(columns: 3, padding: const EdgeInsets.all(16), cells: [
          _StatCell(
            label: t.serverLabel,
            value: switch (serverReachable) { null => '…', true => t.serverActive, false => t.serverDown },
          ),
          _StatCell(label: t.categoryModeFefo, value: t.categoriesCount(_countMode('fefo'))),
          _StatCell(label: t.categoriesLabel, value: '${categories?.length ?? 0}'),
        ]),

        if (canSeeSuppliers) ...[
          const _Gap(),
          _SectionLabel(t.supplierBook),
          _SupplierBook(key: ValueKey('suppliers-$dataGeneration'), wide: wide, canEdit: canEditSuppliers),
        ],

        if (user.isAdmin) ...[
          const _Gap(),
          _SectionLabel(t.localBackup),
          // Keyed: it sits between two sections that are rebuilt after a
          // restore, and must keep its own state (the "done" message).
          _BackupSection(key: const ValueKey('backup'), onDataRestored: _onDataReplaced),
          const _Gap(),
          _SectionLabel(t.identitySection),
          _RestaurantSection(key: ValueKey('restaurant-$dataGeneration'), wide: wide),
        ],

        // Web order: locations, product placement, label format, then reset.
        if (canLocations || canPlace) ...[
          const _Gap(),
          LocationsSection(key: ValueKey('locations-$dataGeneration'), canManage: canLocations, canPlace: canPlace),
        ],

        if (user.isAdmin) ...[
          const _Gap(),
          LabelFormatSection(key: ValueKey('labels-$dataGeneration')),
          const _Gap(),
          const DevicesSection(),
          const _Gap(),
          const SupportAccessSection(),
          const _Gap(),
          const AuditSection(),
          const _Gap(),
          _SectionLabel(t.dangerZone),
          _DangerZone(onWiped: _onDataReplaced),
        ],

        if (canCategories) ...[
          const _Gap(),
          _SectionLabel(t.newCategory),
          _CategoryCreator(onCreated: (c) => _loadCategories(select: c.id)),
          const _Gap(),
          ..._buildCategoryEditor(t, wide),
        ],
      ]),
    );
  }

  List<Widget> _buildCategoryEditor(AppLocalizations t, bool wide) {
    final list = categories;
    if (list == null) {
      return [
        isLoadingCategories
            ? const _Loading()
            : _ErrorRetry(error: categoriesError ?? const ApiException(ApiError.unknown), onRetry: () => _loadCategories()),
      ];
    }
    if (list.isEmpty) return [Text(t.noCategories, style: TextStyle(color: kMuted))];

    final selected = list.firstWhere((c) => c.id == selectedCategoryId, orElse: () => list.first);
    return [
      _SectionLabel(t.activeCategory),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in list)
          _CategoryChip(
            label: c.name,
            selected: c.id == selected.id,
            onTap: () => setState(() => selectedCategoryId = c.id),
          ),
      ]),
      const SizedBox(height: 12),
      // Keyed by id: switching chips gives a fresh editor (fresh draft).
      _CategoryEditor(key: ValueKey(selected.id), category: selected, wide: wide, onSaved: _onCategorySaved),
    ];
  }
}

// ===========================================================================
// Appearance
// ===========================================================================

/// Web parity: shows the theme in use (the system one until the user picks),
/// and remembers the choice.
class _AppearanceSelector extends StatelessWidget {
  const _AppearanceSelector();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final controller = ThemeModeController.instance;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller.mode,
      builder: (_, _, _) => _Segmented<ThemeMode>(
        selected: controller.isDark ? ThemeMode.dark : ThemeMode.light,
        onChanged: controller.set,
        options: [
          _SegmentOption(ThemeMode.light, t.themeLight, icon: Icons.light_mode_outlined),
          _SegmentOption(ThemeMode.dark, t.themeDark, icon: Icons.dark_mode_outlined),
        ],
      ),
    );
  }
}

// ===========================================================================
// Server
// ===========================================================================

class _ServerCard extends StatefulWidget {
  const _ServerCard({required this.reachable, required this.onRetry});
  final bool? reachable;
  final VoidCallback onRetry;

  @override
  State<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<_ServerCard> {
  bool copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: ApiService.baseUrl));
    if (!mounted) return;
    setState(() => copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final scheme = Uri.tryParse(ApiService.baseUrl)?.scheme.toUpperCase() ?? '';
    final reachable = widget.reachable;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
            reachable == false ? Icons.wifi_off : Icons.wifi,
            size: 18,
            color: reachable == false ? kDanger : kInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              switch (reachable) { null => t.serverChecking, true => t.serverReachable, false => t.serverUnreachable },
              style: const TextStyle(fontSize: 14.7),
            ),
          ),
          if (scheme.isNotEmpty) AppChip(scheme),
        ]),
        if (reachable == false)
          TextButton(style: ghostButtonStyle(), onPressed: widget.onRetry, child: Text(t.retry.toUpperCase())),
        const SizedBox(height: 16),
        // Web: underlined address + small Copy button.
        Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLineStrong))),
              child: const SelectableText(
                ApiService.baseUrl,
                maxLines: 1,
                style: TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: _copy,
            icon: Icon(copied ? Icons.check : Icons.copy_outlined, size: 13),
            label: Text((copied ? t.copied : t.copy).toUpperCase()),
          ),
        ]),
        const SizedBox(height: 12),
        Text(t.serverNetworkHint, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.6)),
        if (scheme == 'HTTP') ...[
          const SizedBox(height: 8),
          Text(t.insecureConnectionNote, style: TextStyle(fontSize: 11.8, color: kDanger, height: 1.6)),
        ],
      ]),
    );
  }
}

// ===========================================================================
// Supplier book
// ===========================================================================

class _SupplierBook extends StatefulWidget {
  const _SupplierBook({super.key, required this.wide, required this.canEdit});
  final bool wide;

  /// Without `validate_deliveries` the book can only be read.
  final bool canEdit;
  @override
  State<_SupplierBook> createState() => _SupplierBookState();
}

class _SupplierBookState extends State<_SupplierBook> {
  List<Supplier>? suppliers;
  Object? loadError;
  int? selectedId; // null = creating a new supplier

  final nameCtrl = TextEditingController();
  final contactCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  List<TextEditingController> get _ctrls => [nameCtrl, contactCtrl, emailCtrl, phoneCtrl];

  bool isSaving = false;
  bool isToggling = false;
  Object? formError;
  String? notice;

  @override
  void initState() {
    super.initState();
    for (final c in _ctrls) {
      c.addListener(_refresh);
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _load() async {
    setState(() => loadError = null);
    try {
      final list = await ApiService.getSuppliers();
      if (!mounted) return;
      setState(() => suppliers = _sorted(list));
    } catch (e) {
      if (!mounted) return;
      setState(() => loadError = e);
    }
  }

  /// Web order: active suppliers first, then by name.
  static List<Supplier> _sorted(Iterable<Supplier> list) => [...list]..sort((a, b) {
    if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

  Supplier? get _selected {
    for (final s in suppliers ?? const <Supplier>[]) {
      if (s.id == selectedId) return s;
    }
    return null;
  }

  void _select(Supplier? s, {String? withNotice}) {
    // Filled outside setState: each assignment triggers _refresh.
    nameCtrl.text = s?.name ?? '';
    contactCtrl.text = s?.contact ?? '';
    emailCtrl.text = s?.email ?? '';
    phoneCtrl.text = s?.phone ?? '';
    setState(() {
      selectedId = s?.id;
      formError = null;
      notice = withNotice;
    });
  }

  bool get _dirty {
    final s = _selected;
    if (s == null) return true;
    return nameCtrl.text.trim() != s.name ||
        contactCtrl.text.trim() != (s.contact ?? '') ||
        emailCtrl.text.trim() != (s.email ?? '') ||
        phoneCtrl.text.trim() != (s.phone ?? '');
  }

  bool get _busy => isSaving || isToggling;

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final creating = selectedId == null;
    setState(() {
      isSaving = true;
      formError = null;
      notice = null;
    });
    try {
      final saved = await ApiService.saveSupplier(
        id: selectedId,
        payload: Supplier.payload(
          name: nameCtrl.text,
          contact: contactCtrl.text,
          email: emailCtrl.text,
          phone: phoneCtrl.text,
        ),
      );
      if (!mounted) return;
      setState(() {
        suppliers = _sorted([for (final s in suppliers ?? const <Supplier>[]) if (s.id != saved.id) s, saved]);
        isSaving = false;
      });
      _select(saved, withNotice: creating ? t.supplierCreated : t.supplierSaved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        formError = e;
        isSaving = false;
      });
    }
  }

  /// Web parity: suppliers are deactivated / reactivated, never deleted, so
  /// past batches and deliveries keep their supplier.
  Future<void> _toggleActive() async {
    final s = _selected;
    if (s == null) return;
    final t = AppLocalizations.of(context)!;
    setState(() {
      isToggling = true;
      formError = null;
      notice = null;
    });
    try {
      final updated = await ApiService.setSupplierActive(s.id, !s.isActive);
      if (!mounted) return;
      setState(() {
        suppliers = _sorted([for (final x in suppliers!) if (x.id != updated.id) x, updated]);
        isToggling = false;
        notice = updated.isActive ? t.supplierReactivated(updated.name) : t.supplierDeactivated(updated.name);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        formError = e;
        isToggling = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    if (suppliers == null) {
      return loadError == null ? const _Loading() : _ErrorRetry(error: loadError!, onRetry: _load);
    }

    // Read only: nothing to create, a form only once a supplier is picked.
    final showForm = widget.canEdit || _selected != null;

    Widget list = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.canEdit)
        _SupplierTile(
          icon: Icons.add,
          title: t.newSupplier,
          selected: selectedId == null,
          onTap: _busy ? null : () => _select(null),
        ),
      for (final s in suppliers!) ...[
        const SizedBox(height: 6),
        _SupplierTile(
          title: s.name,
          subtitle: s.contact ?? s.phone ?? s.email,
          selected: s.id == selectedId,
          active: s.isActive,
          onTap: _busy ? null : () => _select(s),
        ),
      ],
    ]);

    // Web: lg:grid-cols-[200px_1fr], list limited to 260 px and scrollable.
    if (widget.wide) {
      list = ConstrainedBox(constraints: const BoxConstraints(maxHeight: 260), child: SingleChildScrollView(child: list));
    }
    return widget.wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 200, child: list),
      const SizedBox(width: 12),
      Expanded(child: showForm ? _buildForm(t) : const SizedBox.shrink()),
    ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      list,
      if (showForm) ...[
        const SizedBox(height: 12),
        _buildForm(t),
      ],
    ]);
  }

  Widget _buildForm(AppLocalizations t) {
    final s = _selected;
    final canSubmit = nameCtrl.text.trim().isNotEmpty && _dirty && !_busy;
    final editable = widget.canEdit && !_busy;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s?.name ?? t.newSupplier, style: displayStyle(18)),
        const SizedBox(height: 20),
        _FieldGrid(columns: widget.wide ? 2 : 1, children: [
          _LabeledField(label: t.name, controller: nameCtrl, maxLength: 100, enabled: editable),
          _LabeledField(label: t.contact, controller: contactCtrl, maxLength: 100, enabled: editable),
          _LabeledField(
            label: t.email, controller: emailCtrl, maxLength: 150, enabled: editable,
            keyboardType: TextInputType.emailAddress,
          ),
          _LabeledField(
            label: t.phone, controller: phoneCtrl, maxLength: 30, enabled: editable,
            keyboardType: TextInputType.phone,
          ),
        ]),
        _Feedback(error: formError, notice: notice),
        if (widget.canEdit) const SizedBox(height: 20),
        if (widget.canEdit) _Footer(
          wide: widget.wide,
          message: t.supplierHint,
          actions: [
            if (s != null)
              OutlinedButton(
                // Web: "Désactiver" in danger style, "Réactiver" in neutral style.
                style: (s.isActive
                    ? hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger)
                    : hoverFillStyle()),
                onPressed: _busy ? null : _toggleActive,
                child: isToggling
                    ? _spinner()
                    : Text((s.isActive ? t.disableLabel : t.reactivateLabel).toUpperCase()),
              ),
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: canSubmit ? _submit : null,
              icon: isSaving ? _spinner(color: kOnInk) : const Icon(Icons.save_outlined, size: 18),
              label: Text((s == null ? t.create : t.save).toUpperCase()),
            ),
          ],
        ),
      ]),
    );
  }
}

class _SupplierTile extends StatelessWidget {
  const _SupplierTile({
    required this.title, required this.selected, required this.onTap,
    this.subtitle, this.icon, this.active,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;

  /// null for the "New supplier" tile (no status dot).
  final bool? active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Opacity(
      opacity: active == false ? 0.55 : 1, // web: inactive suppliers are dimmed
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kSurface : null,
          border: Border.all(color: selected ? kInk : kLine),
        ),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 14, color: kInk), const SizedBox(width: 8)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.8)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.2, color: kMuted)),
            ]),
          ),
          if (active != null) ...[
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: active! ? kStable : kFaint),
            ),
          ],
        ]),
      ),
    ),
  );
}

// ===========================================================================
// Backup (admins)
// ===========================================================================

/// The two kovo backup files, made and checked by the server, which asks the
/// admin's password every time:
/// - data (stock, history, settings);
/// - accounts (never any password). A restored account has no password: its
///   owner chooses a new one at sign-in, then an admin confirms it.
/// Restore the accounts first, then the data (empty stock only), so the
/// history links back to the people.
class _BackupSection extends StatefulWidget {
  const _BackupSection({super.key, required this.onDataRestored});
  final VoidCallback onDataRestored;
  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

/// A restore preview the admin has seen, and what is needed to run it.
typedef _Checked<T> = ({T preview, String password, String? confirmName});

class _BackupSectionState extends State<_BackupSection> {
  /// The button that is working, or null.
  String? running;
  Object? error;
  String? notice;

  bool get _busy => running != null;

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// e.g. "le-carre-data-2026-10-28.json" / "le-carre-accounts-2026-10-28.json".
  String _fileName(BackupKind kind) {
    final restaurant = restaurantNotifier.value;
    final raw = (restaurant?.name ?? '').toLowerCase();
    final slug = raw.replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final day = restaurant?.today ?? DateTime.now();
    return '${slug.isEmpty ? 'economat' : slug}-${kind.name}-${day.year}-${_two(day.month)}-${_two(day.day)}.json';
  }

  void _clearMessages() => setState(() {
    error = null;
    notice = null;
  });

  /// Runs [action] with the spinner on [button]; shows what went wrong.
  Future<void> _run(String button, ApiError fallback, Future<void> Function() action) async {
    setState(() => running = button);
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = e is ApiException ? e : ApiException(fallback));
    } finally {
      if (mounted) setState(() => running = null);
    }
  }

  Future<void> _export(BackupKind kind) async {
    final t = AppLocalizations.of(context)!;
    final accounts = kind == BackupKind.accounts;
    final title = accounts ? t.exportAccountsLabel : t.exportDataLabel;
    _clearMessages();
    // The dialog asks the password and calls the server; it returns the
    // file's bytes, or null if cancelled.
    final exported = await showDialog<(Uint8List, String)>(
      context: context,
      builder: (_) => _AdminPasswordDialog(
        title: title,
        message: accounts ? t.exportAccountsMessage : t.exportDataMessage,
        actionLabel: t.exportLabel,
        run: (password) => ApiService.exportBackup(kind, password),
      ),
    );
    if (exported == null || !mounted) return;
    await _run('export-${kind.name}', ApiError.exportFailed, () async {
      // file_picker >= 13: static API, the plugin writes `bytes` itself on every platform.
      final uri = await FilePicker.saveFile(
        dialogTitle: title,
        fileName: _fileName(kind),
        bytes: exported.$1,
        mimeType: 'application/json',
      );
      if (uri != null && mounted) setState(() => notice = accounts ? t.accountsExportDone : t.dataExportDone);
    });
  }

  /// null if cancelled, or not a file of this kind (the reason is shown).
  Future<BackupFile?> _pickBackup(BackupKind kind, String dialogTitle) async {
    final file = await FilePicker.pickFile(dialogTitle: dialogTitle, type: FileType.custom, allowedExtensions: const ['json']);
    if (file == null || !mounted) return null;
    try {
      return BackupFile.read(await file.readAsBytes(), kind);
    } catch (e) {
      if (mounted) setState(() => error = e);
      return null;
    }
  }

  /// Admin password + dry run (nothing written). A file from another
  /// restaurant also needs that restaurant's name typed.
  Future<_Checked<T>?> _check<T>({
    required String title,
    required String message,
    required String button,
    required Future<T> Function(String password, String? confirmName) dryRun,
  }) async {
    final t = AppLocalizations.of(context)!;
    final answer = await showDialog<(({T? preview, String? otherRestaurant}), String)>(
      context: context,
      builder: (_) => _AdminPasswordDialog<({T? preview, String? otherRestaurant})>(
        title: title,
        message: message,
        actionLabel: t.nextLabel,
        run: (password) async {
          try {
            return (preview: await dryRun(password, null), otherRestaurant: null);
          } on ApiException catch (e) {
            if (e.error != ApiError.otherRestaurant) rethrow;
            return (preview: null, otherRestaurant: e.extra['restaurant_name']?.toString() ?? '');
          }
        },
      ),
    );
    if (answer == null || !mounted) return null;
    final (result, password) = answer;
    final other = result.otherRestaurant;
    if (other == null) return (preview: result.preview as T, password: password, confirmName: null);

    final name = await showDialog<String>(context: context, builder: (_) => _OtherRestaurantDialog(name: other));
    if (name == null || !mounted) return null;
    _Checked<T>? checked;
    await _run(button, ApiError.restoreFailed, () async {
      checked = (preview: await dryRun(password, name), password: password, confirmName: name);
    });
    return mounted ? checked : null;
  }

  /// File -> password + preview -> what will happen -> restore.
  Future<void> _restoreAccounts() async {
    final t = AppLocalizations.of(context)!;
    _clearMessages();
    final file = await _pickBackup(BackupKind.accounts, t.restoreAccountsLabel);
    if (file == null || !mounted) return;
    final checked = await _check(
      title: t.restoreAccountsLabel,
      message: t.restoreAccountsMessage,
      button: 'restore-accounts',
      dryRun: (password, name) => ApiService.restoreAccounts(file, password, dryRun: true, confirmName: name),
    );
    if (checked == null || !mounted) return;
    if (!await _confirmAccountsRestore(checked.preview) || !mounted) return;
    await _run('restore-accounts', ApiError.restoreFailed, () async {
      final done = await ApiService.restoreAccounts(file, checked.password, dryRun: false, confirmName: checked.confirmName);
      if (mounted) setState(() => notice = t.restoreAccountsDone(done.created));
    });
  }

  Future<bool> _confirmAccountsRestore(AccountsRestoreResult preview) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text(t.restoreAccountsPreviewTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.restoreAccountsPreview(preview.created, preview.kept), style: TextStyle(fontSize: 13, height: 1.5, color: kInkSoft)),
            if (preview.invalid > 0) ...[
              const SizedBox(height: 8),
              Text(t.restoreAccountsInvalid(preview.invalid), style: TextStyle(fontSize: 13, height: 1.5, color: kMuted)),
            ],
          ]),
        ),
        actions: [
          TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.cancel.toUpperCase())),
          FilledButton(
            style: solidButtonStyle(),
            onPressed: preview.created > 0 ? () => Navigator.of(dialogContext).pop(true) : null,
            child: Text(t.restoreLabel.toUpperCase()),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// File -> password + preview -> people without an account? (restore the
  /// accounts first) -> what will happen -> restore. Empty stock only.
  Future<void> _restoreData() async {
    final t = AppLocalizations.of(context)!;
    _clearMessages();
    final file = await _pickBackup(BackupKind.data, t.restoreDataLabel);
    if (file == null || !mounted) return;
    final checked = await _check(
      title: t.restoreDataLabel,
      message: t.restoreDataMessage,
      button: 'restore-data',
      dryRun: (password, name) => ApiService.restoreData(file, password, dryRun: true, confirmName: name),
    );
    if (checked == null || !mounted) return;
    final preview = checked.preview;
    // Guard rail: people in the file without an account here would lose the
    // link to their movements and deliveries (only their name would stay).
    if (preview.missingPeople > 0) {
      final choice = await _askAboutMissingPeople(preview);
      if (choice == null || !mounted) return;
      if (choice == _MissingPeople.restoreAccountsFirst) {
        await _restoreAccounts(); // then "Restore data" again: the links will be there
        return;
      }
    }
    if (!await _confirmDataRestore(preview) || !mounted) return;
    await _run('restore-data', ApiError.restoreFailed, () async {
      await ApiService.restoreData(file, checked.password, dryRun: false, confirmName: checked.confirmName);
      // The restored settings (name, currency...) show everywhere at once.
      try {
        await ApiService.getPublicSettings();
      } catch (_) {}
      notifyDataChanged();
      if (!mounted) return;
      setState(() => notice = t.restoreDataDone);
      widget.onDataRestored();
    });
  }

  Future<_MissingPeople?> _askAboutMissingPeople(DataRestoreResult preview) {
    final t = AppLocalizations.of(context)!;
    return showDialog<_MissingPeople>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text(t.missingPeopleTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.missingPeopleMessage(preview.missingPeople), style: TextStyle(fontSize: 13, height: 1.5, color: kInkSoft)),
            if (preview.missingNames.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(t.missingPeopleNames(preview.missingNames.join(', ')), style: TextStyle(fontSize: 13, height: 1.5, color: kMuted)),
            ],
          ]),
        ),
        actions: [
          TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(dialogContext).pop(), child: Text(t.cancel.toUpperCase())),
          OutlinedButton(
            style: hoverFillStyle(),
            onPressed: () => Navigator.of(dialogContext).pop(_MissingPeople.restoreAnyway),
            child: Text(t.restoreAnyway.toUpperCase()),
          ),
          FilledButton(
            style: solidButtonStyle(),
            onPressed: () => Navigator.of(dialogContext).pop(_MissingPeople.restoreAccountsFirst),
            child: Text(t.restoreAccountsFirst.toUpperCase()),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDataRestore(DataRestoreResult preview) async {
    final t = AppLocalizations.of(context)!;
    final muted = TextStyle(fontSize: 13, height: 1.5, color: kMuted);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text(t.restoreDataPreviewTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              t.restoreDataPreview(
                preview.count('categories'), preview.count('suppliers'), preview.count('articles'), preview.count('lots'),
                preview.count('movements'), preview.count('deliveries'), preview.count('locations'),
              ),
              style: TextStyle(fontSize: 13, height: 1.5, color: kInkSoft),
            ),
            if (preview.skipped > 0) ...[const SizedBox(height: 8), Text(t.restoreDataSkipped(preview.skipped), style: muted)],
          ]),
        ),
        actions: [
          TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.cancel.toUpperCase())),
          FilledButton(
            style: solidButtonStyle(),
            onPressed: preview.counts.values.any((n) => n > 0) ? () => Navigator.of(dialogContext).pop(true) : null,
            child: Text(t.restoreLabel.toUpperCase()),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final style = hoverFillStyle().copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(36)));
    Widget button(String id, IconData icon, String label, VoidCallback onPressed) => OutlinedButton.icon(
      style: style,
      onPressed: _busy ? null : onPressed,
      icon: running == id ? _spinner() : Icon(icon, size: 18),
      label: Text(label.toUpperCase()),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      button('export-data', Icons.download_outlined, t.exportDataLabel, () => _export(BackupKind.data)),
      const SizedBox(height: 12),
      button('export-accounts', Icons.lock_outline, t.exportAccountsLabel, () => _export(BackupKind.accounts)),
      const SizedBox(height: 12),
      button('restore-accounts', Icons.manage_accounts_outlined, t.restoreAccountsLabel, _restoreAccounts),
      const SizedBox(height: 12),
      // After the accounts (see _restoreData); the server wants an empty stock.
      button('restore-data', Icons.upload_outlined, t.restoreDataLabel, _restoreData),
      const SizedBox(height: 12),
      Text(t.backupSensitiveNote, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.6)),
      _Feedback(error: error, notice: notice),
    ]);
  }
}

/// Data restore, people without an account here: what the admin chose.
enum _MissingPeople { restoreAnyway, restoreAccountsFirst }

/// The file comes from another restaurant: its name must be typed.
class _OtherRestaurantDialog extends StatefulWidget {
  const _OtherRestaurantDialog({required this.name});
  final String name;
  @override
  State<_OtherRestaurantDialog> createState() => _OtherRestaurantDialogState();
}

class _OtherRestaurantDialogState extends State<_OtherRestaurantDialog> {
  final ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  bool get _matches => ctrl.text.trim().toLowerCase() == widget.name.trim().toLowerCase() && widget.name.isNotEmpty;

  void _confirm() {
    if (_matches) Navigator.of(context).pop(ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(t.otherRestaurantTitle),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.otherRestaurantMessage(widget.name), style: TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            autofocus: true,
            autocorrect: false,
            decoration: InputDecoration(hintText: widget.name),
            onSubmitted: (_) => _confirm(),
          ),
        ]),
      ),
      actions: [
        TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(context).pop(), child: Text(t.cancel.toUpperCase())),
        FilledButton(style: solidButtonStyle(), onPressed: _matches ? _confirm : null, child: Text(t.nextLabel.toUpperCase())),
      ],
    );
  }
}

/// Asks the admin's password, then calls [run] with it (exports, restores and
/// the reset: the server checks the password). Stays open when the call
/// fails; on success pops (result, password).
class _AdminPasswordDialog<T> extends StatefulWidget {
  const _AdminPasswordDialog({required this.title, required this.message, required this.actionLabel, required this.run});
  final String title;
  final String message;
  final String actionLabel;
  final Future<T> Function(String password) run;

  @override
  State<_AdminPasswordDialog<T>> createState() => _AdminPasswordDialogState<T>();
}

class _AdminPasswordDialogState<T> extends State<_AdminPasswordDialog<T>> {
  final ctrl = TextEditingController();
  bool isChecking = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (ctrl.text.isEmpty || isChecking) return;
    setState(() {
      isChecking = true;
      error = null;
    });
    final password = ctrl.text;
    try {
      final result = await widget.run(password);
      if (!mounted) return;
      Navigator.of(context).pop((result, password));
    } catch (e) {
      if (!mounted) return;
      ctrl.clear();
      setState(() {
        isChecking = false;
        error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(widget.title),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.message, style: TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
          const SizedBox(height: 16),
          FieldLabel(t.password),
          TextField(
            controller: ctrl,
            autofocus: true,
            obscureText: true,
            enabled: !isChecking,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _confirm(),
          ),
          _Feedback(error: error),
        ]),
      ),
      actions: [
        TextButton(
          style: ghostButtonStyle(),
          onPressed: isChecking ? null : () => Navigator.of(context).pop(),
          child: Text(t.cancel.toUpperCase()),
        ),
        FilledButton(
          style: solidButtonStyle(),
          onPressed: ctrl.text.isNotEmpty && !isChecking ? _confirm : null,
          child: isChecking ? _spinner(color: kOnInk) : Text(widget.actionLabel.toUpperCase()),
        ),
      ],
    );
  }
}

// ===========================================================================
// Restaurant settings (admins)
// ===========================================================================

class _RestaurantSection extends StatefulWidget {
  const _RestaurantSection({super.key, required this.wide});
  final bool wide;
  @override
  State<_RestaurantSection> createState() => _RestaurantSectionState();
}

class _RestaurantSectionState extends State<_RestaurantSection> {
  RestaurantSettings? saved;
  Object? loadError;
  bool isSaving = false;
  Object? error;
  String? notice;

  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();
  final symbolCtrl = TextEditingController();
  final decimalsCtrl = TextEditingController();
  final zoneCtrl = TextEditingController();
  final prefixCtrl = TextEditingController();
  final retentionCtrl = TextEditingController();
  String position = 'after';
  String language = 'fr';

  List<TextEditingController> get _ctrls =>
      [nameCtrl, codeCtrl, symbolCtrl, decimalsCtrl, zoneCtrl, prefixCtrl, retentionCtrl];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loadError = null);
    try {
      final settings = await ApiService.getSettings();
      if (!mounted) return;
      setState(() => _fill(settings));
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  void _fill(RestaurantSettings s) {
    saved = s;
    nameCtrl.text = s.name;
    codeCtrl.text = s.currency.code;
    symbolCtrl.text = s.currency.symbol;
    decimalsCtrl.text = '${s.currency.decimals}';
    position = s.currency.position;
    zoneCtrl.text = s.timeZone;
    language = s.language;
    prefixCtrl.text = s.lotCodePrefix;
    retentionCtrl.text = '${s.historyRetentionDays}';
  }

  /// Only what differs from the server.
  Map<String, dynamic> get _changes {
    final s = saved!;
    final name = nameCtrl.text.trim();
    final code = codeCtrl.text.trim().toUpperCase();
    final symbol = symbolCtrl.text.trim();
    final decimals = int.tryParse(decimalsCtrl.text) ?? -1;
    final zone = zoneCtrl.text.trim();
    final prefix = prefixCtrl.text.trim().toUpperCase();
    final retention = int.tryParse(retentionCtrl.text) ?? 0;
    final currencyChanged = code != s.currency.code || symbol != s.currency.symbol ||
        decimals != s.currency.decimals || position != s.currency.position;
    return {
      if (name != s.name) 'name': name,
      if (currencyChanged) 'currency': {'code': code, 'symbol': symbol, 'decimals': decimals, 'position': position},
      if (zone != s.timeZone) 'time_zone': zone,
      if (language != s.language) 'language': language,
      if (prefix != s.lotCodePrefix) 'lot_code_prefix': prefix,
      if (retention != s.historyRetentionDays) 'history_retention_days': retention,
    };
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context)!;
    final changes = _changes;
    setState(() {
      isSaving = true;
      error = null;
      notice = null;
    });
    try {
      final updated = await ApiService.updateSettings(changes);
      notifyDataChanged(); // a new time zone can change "today"
      if (!mounted) return;
      setState(() {
        _fill(updated);
        isSaving = false;
        notice = t.settingsSaved;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSaving = false;
        error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    if (saved == null) {
      return loadError == null ? const _Loading() : _ErrorRetry(error: loadError!, onRetry: _load);
    }
    final dirty = _changes.isNotEmpty;
    Widget field(String label, TextEditingController ctrl, int maxLength, {TextInputType? keyboardType}) => _LabeledField(
      label: label, controller: ctrl, maxLength: maxLength, enabled: !isSaving,
      keyboardType: keyboardType, onChanged: () => setState(() {}),
    );
    final columns = widget.wide ? 2 : 1;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.identityHint, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.6)),
        const SizedBox(height: 16),
        field(t.restaurantName, nameCtrl, 120),
        const SizedBox(height: 12),
        _FieldGrid(columns: columns, children: [
          field(t.currencyCode, codeCtrl, 3),
          field(t.currencySymbol, symbolCtrl, 8),
          field(t.currencyDecimals, decimalsCtrl, 1, keyboardType: TextInputType.number),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FieldLabel(t.currencyPosition),
            _Segmented<String>(
              selected: position,
              onChanged: isSaving ? (_) {} : (v) => setState(() => position = v),
              options: [_SegmentOption('before', t.currencyBefore), _SegmentOption('after', t.currencyAfter)],
            ),
          ]),
          field(t.timeZoneLabel, zoneCtrl, 64),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FieldLabel(t.restaurantLanguage),
            _Segmented<String>(
              selected: language,
              onChanged: isSaving ? (_) {} : (v) => setState(() => language = v),
              options: const [_SegmentOption('fr', 'Français'), _SegmentOption('en', 'English')],
            ),
          ]),
          field(t.lotCodePrefix, prefixCtrl, 6),
          field(t.historyRetention, retentionCtrl, 4, keyboardType: TextInputType.number),
        ]),
        _Feedback(error: error, notice: notice),
        const SizedBox(height: 20),
        _Footer(
          wide: true,
          message: dirty ? t.unsavedChanges : t.upToDate,
          actions: [
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: dirty && !isSaving ? _save : null,
              icon: isSaving ? _spinner(color: kOnInk) : const Icon(Icons.save_outlined, size: 18),
              label: Text(t.save.toUpperCase()),
            ),
          ],
        ),
      ]),
    );
  }
}

// ===========================================================================
// Danger zone
// ===========================================================================

class _DangerZone extends StatefulWidget {
  const _DangerZone({required this.onWiped});
  final VoidCallback onWiped;
  @override
  State<_DangerZone> createState() => _DangerZoneState();
}

class _DangerZoneState extends State<_DangerZone> {
  static const _confirmWord = 'RESET';
  final ctrl = TextEditingController();
  String? notice;

  @override
  void initState() {
    super.initState();
    ctrl.addListener(_refresh);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _wipe() async {
    final t = AppLocalizations.of(context)!;
    setState(() => notice = null);
    final done = await showDialog<(bool, String)>(
      context: context,
      builder: (_) => _AdminPasswordDialog<bool>(
        title: t.resetDatabaseTitle,
        message: t.resetPasswordMessage,
        actionLabel: t.resetAction,
        run: (password) async {
          await ApiService.resetDatabase(password);
          return true;
        },
      ),
    );
    if (done == null) return;
    notifyDataChanged();
    if (!mounted) return;
    ctrl.clear();
    setState(() => notice = t.resetDone);
    widget.onWiped();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    // Case-sensitive on purpose: "RESET" must be typed in capitals (stray
    // spaces around it are ignored).
    final armed = ctrl.text.trim() == _confirmWord;

    // Web: card with a red border, small red title, outline danger button.
    return _Card(
      borderColor: kDanger,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.resetDatabaseTitle, style: TextStyle(fontSize: 15.2, color: kDanger)),
        const SizedBox(height: 8),
        Text(t.resetDatabaseMessage, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.6)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(hintText: t.resetConfirmHint),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
            onPressed: armed ? _wipe : null,
            icon: const Icon(Icons.delete_outline, size: 14),
            label: Text(t.resetAction.toUpperCase()),
          ),
        ]),
        _Feedback(notice: notice),
      ]),
    );
  }
}

// ===========================================================================
// Categories
// ===========================================================================

class _CategoryCreator extends StatefulWidget {
  const _CategoryCreator({required this.onCreated});
  final ValueChanged<CategoryRules> onCreated;
  @override
  State<_CategoryCreator> createState() => _CategoryCreatorState();
}

class _CategoryCreatorState extends State<_CategoryCreator> {
  final ctrl = TextEditingController();
  bool isCreating = false;
  Object? error;
  String? notice;

  @override
  void initState() {
    super.initState();
    ctrl.addListener(_refresh);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _canAdd => ctrl.text.trim().isNotEmpty && !isCreating;

  Future<void> _create() async {
    final t = AppLocalizations.of(context)!;
    setState(() {
      isCreating = true;
      error = null;
      notice = null;
    });
    try {
      final created = await ApiService.createCategory(ctrl.text);
      notifyDataChanged();
      if (!mounted) return;
      ctrl.clear();
      setState(() {
        isCreating = false;
        notice = t.categoryCreated;
      });
      widget.onCreated(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isCreating = false;
        error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: ctrl,
            enabled: !isCreating,
            inputFormatters: [LengthLimitingTextInputFormatter(50)], // Category.name max_length
            decoration: InputDecoration(hintText: t.categoryNameHint),
            onSubmitted: (_) {
              if (_canAdd) _create();
            },
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          style: solidButtonStyle(),
          onPressed: _canAdd ? _create : null,
          icon: isCreating ? _spinner(color: kOnInk) : const Icon(Icons.add, size: 18),
          label: Text(t.add.toUpperCase()),
        ),
      ]),
      _Feedback(error: error, notice: notice),
    ]);
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, child: AppChip(label, active: selected));
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({super.key, required this.category, required this.wide, required this.onSaved});
  final CategoryRules category;
  final bool wide;
  final ValueChanged<CategoryRules> onSaved;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late CategoryRules saved = widget.category;
  late CategoryRules draft = widget.category;

  late final thresholdCtrl = TextEditingController(text: '${saved.defaultThreshold}');
  late final criticalCtrl = TextEditingController(text: '${saved.criticalThreshold}');
  late final soonCtrl = TextEditingController(text: '${saved.soonExpiresDays}');
  late final autoCtrl = TextEditingController(text: '${saved.autoExpirationDays ?? 0}');

  bool isSaving = false;
  Object? error;

  bool get dirty => !draft.sameRulesAs(saved);

  @override
  void dispose() {
    thresholdCtrl.dispose();
    criticalCtrl.dispose();
    soonCtrl.dispose();
    autoCtrl.dispose();
    super.dispose();
  }

  void _setMode(String mode) => setState(() => draft = draft.copyWith(mode: mode));

  Future<void> _save() async {
    setState(() {
      isSaving = true;
      error = null;
    });
    try {
      final updated = await ApiService.updateCategoryRules(draft);
      notifyDataChanged();
      if (!mounted) return;
      // Normalizes fields left empty (treated as 0) with the server values.
      thresholdCtrl.text = '${updated.defaultThreshold}';
      criticalCtrl.text = '${updated.criticalThreshold}';
      soonCtrl.text = '${updated.soonExpiresDays}';
      if (updated.autoExpirationDays != null) autoCtrl.text = '${updated.autoExpirationDays}';
      setState(() {
        saved = updated;
        draft = updated;
        isSaving = false;
      });
      widget.onSaved(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSaving = false;
        error = e;
      });
    }
  }

  static String _modeLabel(AppLocalizations t, String mode) =>
      mode == 'fefo' ? t.modeFefoStrict : t.categoryModeStandard;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final autoDays = saved.autoExpirationDays;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(saved.name, style: displayStyle(20))),
          // Saved mode (not the draft one), like the mockup.
          Eyebrow(_modeLabel(t, saved.mode)),
        ]),
        const SizedBox(height: 16),
        FieldLabel(t.managementMode),
        _Segmented<String>(
          height: 36,
          fontSize: 9.9,
          selected: draft.mode,
          onChanged: isSaving ? (_) {} : _setMode,
          options: [
            _SegmentOption('standard', t.categoryModeStandard),
            _SegmentOption('fefo', t.modeFefoStrict),
          ],
        ),
        const SizedBox(height: 20),
        _FieldGrid(
          columns: widget.wide ? 2 : 1,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _NumberField(
              label: t.categoryThreshold,
              controller: thresholdCtrl,
              enabled: !isSaving,
              onChanged: (v) => setState(() => draft = draft.copyWith(defaultThreshold: v)),
            ),
            _NumberField(
              label: t.criticalLevel,
              controller: criticalCtrl,
              enabled: !isSaving,
              onChanged: (v) => setState(() => draft = draft.copyWith(criticalThreshold: v)),
            ),
            _NumberField(
              label: t.expiringSoon,
              controller: soonCtrl,
              suffix: t.daysSuffix,
              enabled: !isSaving,
              onChanged: (v) => setState(() => draft = draft.copyWith(soonExpiresDays: v)),
            ),
            // Web: editable when the category has an automatic expiry,
            // otherwise the expiry is typed at delivery.
            if (autoDays != null)
              _NumberField(
                label: t.autoExpiryLabel,
                controller: autoCtrl,
                suffix: t.daysSuffix,
                enabled: !isSaving,
                onChanged: (v) => setState(() => draft = draft.copyWith(autoExpirationDays: v)),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(t.expiryEnteredAtDelivery, style: TextStyle(fontSize: 11.5, color: kMuted)),
              ),
          ],
        ),
        _Feedback(error: error),
        const SizedBox(height: 20),
        _Footer(
          wide: true,
          message: dirty ? t.unsavedChanges : t.upToDate,
          actions: [
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: dirty && !isSaving ? _save : null,
              icon: isSaving ? _spinner(color: kOnInk) : const Icon(Icons.save_outlined, size: 18),
              label: Text(t.save.toUpperCase()),
            ),
          ],
        ),
      ]),
    );
  }
}

// ===========================================================================
// Small building blocks for this panel
// ===========================================================================

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12), // web: Eyebrow then mt-3
    child: Eyebrow(text),
  );
}

class _Gap extends StatelessWidget {
  const _Gap();
  @override
  Widget build(BuildContext context) => const SizedBox(height: 32); // web gap-8
}

/// Web `.card p-4`.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.borderColor});
  final Widget child;

  /// Default: the normal line color (danger zone: kDanger).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: kPaper, border: Border.all(color: borderColor ?? kLine)),
    child: child,
  );
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: labelStyle(size: 9.3).copyWith(fontWeight: FontWeight.w400, letterSpacing: 1.5)),
    const SizedBox(height: 4),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.8)),
  ]);
}

class _SegmentOption<T> {
  const _SegmentOption(this.value, this.label, {this.icon, this.enabled = true});
  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
}

/// Row of equal-width exclusive buttons (Appearance, Management mode).
class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.options, required this.selected, required this.onChanged,
    this.height = 44, this.fontSize = 11.2,
  });
  final List<_SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Row(children: [
    for (var i = 0; i < options.length; i++) ...[
      if (i > 0) const SizedBox(width: 8),
      Expanded(child: _segment(options[i])),
    ],
  ]);

  Widget _segment(_SegmentOption<T> o) {
    final isSelected = o.value == selected;
    final fg = isSelected ? kOnInk : (o.enabled ? kMuted : kLine);
    return InkWell(
      onTap: (o.enabled && !isSelected) ? () => onChanged(o.value) : null,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? kInk : null,
          border: Border.all(color: isSelected ? kInk : kLine),
        ),
        // scaleDown: on a phone, "FEFO STRICT" shrinks instead of overflowing.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (o.icon != null) ...[Icon(o.icon, size: 15, color: fg), const SizedBox(width: 8)],
            Text(
              o.label.toUpperCase(),
              style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, letterSpacing: fontSize * 0.15, color: fg),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Grid of fields in [columns] columns (1 on phone, 2 on large screens).
class _FieldGrid extends StatelessWidget {
  const _FieldGrid({
    required this.columns,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });
  final int columns;
  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12)); // web gap-3
      rows.add(Row(crossAxisAlignment: crossAxisAlignment, children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const SizedBox(width: 12),
          Expanded(child: i + c < children.length ? children[i + c] : const SizedBox.shrink()),
        ],
      ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    this.maxLength,
    this.keyboardType,
    this.enabled = true,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool enabled;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FieldLabel(label),
    TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: [if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
      onChanged: onChanged == null ? null : (_) => onChanged!(),
    ),
  ]);
}

/// Integer field >= 0 with ▲/▼ arrows (equivalent of <input type=number> on the web).
class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.suffix,
    this.enabled = true,
  });
  final String label;
  final TextEditingController controller;
  final ValueChanged<int> onChanged;
  final String? suffix;
  final bool enabled;

  void _bump(int delta) {
    final next = math.max(0, (int.tryParse(controller.text) ?? 0) + delta);
    controller.text = '$next';
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FieldLabel(label),
    TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
      onChanged: (v) => onChanged(int.tryParse(v) ?? 0),
      decoration: InputDecoration(
        suffixText: suffix,
        suffixIcon: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          InkWell(onTap: enabled ? () => _bump(1) : null, child: const Icon(Icons.keyboard_arrow_up, size: 18)),
          InkWell(onTap: enabled ? () => _bump(-1) : null, child: const Icon(Icons.keyboard_arrow_down, size: 18)),
        ]),
      ),
    ),
  ]);
}

/// Message line + action buttons at the bottom of a card.
class _Footer extends StatelessWidget {
  const _Footer({required this.message, required this.actions, required this.wide});
  final String message;
  final List<Widget> actions;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Text(message, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.4));
    // Wrap: on a narrow phone the buttons move to the next line instead of overflowing.
    final buttons = Wrap(
      alignment: WrapAlignment.end,
      spacing: 10,
      runSpacing: 10,
      children: actions,
    );
    // Decided on the card's REAL width, not the screen's: in wide mode the
    // supplier form only gets ~420 px, too narrow for text + 2 buttons side by side.
    return LayoutBuilder(builder: (context, constraints) {
      final sideBySide = wide && constraints.maxWidth >= 520;
      return sideBySide
          ? Row(children: [Expanded(child: text), const SizedBox(width: 16), buttons])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        text,
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight, child: buttons),
      ]);
    });
  }
}

/// Error (red) or confirmation (ink) under an action. Nothing if both are null.
class _Feedback extends StatelessWidget {
  const _Feedback({this.error, this.notice});
  final Object? error;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    if (error == null && notice == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        error != null ? t.apiError(error!) : notice!,
        style: TextStyle(fontSize: 12.5, color: error != null ? kDanger : kInkSoft),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.apiError(error), style: TextStyle(fontSize: 13, color: kDanger)),
      const SizedBox(height: 10),
      OutlinedButton(style: hoverFillStyle(), onPressed: onRetry, child: Text(t.retry.toUpperCase())),
    ]);
  }
}

Widget _spinner({Color? color}) => SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: color ?? kInk));