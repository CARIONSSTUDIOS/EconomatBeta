import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/session.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> showSettingsPanel(BuildContext context) {
  return showGeneralDialog(
      context: context,
      barrierLabel: 'Settings',
      barrierColor: Colors.black.withAlpha(90),
      barrierDismissible: true, // enables Esc (the tap-outside is handled by the panel)
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => Stack(children: [
        // Screen blur behind the panel
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(color: Colors.black.withValues(alpha: 0.15)),
          ),
        ),
        const _SettingsPanel(),
      ]),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      }
  );
}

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
      final list = await ApiService.getCategoryRules();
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

  void _onDatabaseWiped() {
    setState(() => dataGeneration++);
    _loadCategories();
  }

  int _countMode(String mode) => categories?.where((c) => c.mode == mode).length ?? 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 700;
      return Stack(children: [
        Positioned.fill(
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => Navigator.of(context).pop()),
        ),
        Align(
          alignment: wide ? Alignment.centerRight : Alignment.center,
          child: Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SizedBox(
              width: wide ? math.min(760, constraints.maxWidth) : constraints.maxWidth,
              height: constraints.maxHeight,
              child: SafeArea(child: _buildContent(context, wide)),
            ),
          ),
        ),
      ]);
    });
  }

  Widget _buildContent(BuildContext context, bool wide) {
    final t = AppLocalizations.of(context)!;
    final user = sessionController.value?.user;
    if (user == null) return const SizedBox.shrink();

    // Same rights as the server-side checks (suppliers & categories views).
    final canSuppliers = user.hasAnyPermission(const ['validate_deliveries']);
    final canCategories = user.hasAnyPermission(const ['manage_categories', 'edit_thresholds']);
    // Web: backup is gated by manage_users, identity/danger zone by the admin role.
    final canBackup = user.hasAnyPermission(const ['manage_users']);
    final pad = wide ? 32.0 : 20.0;

    return Column(children: [
      Container(
        padding: EdgeInsetsGeometry.fromLTRB(pad, 20, 16, 16),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.settings.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 3, color: kMuted)),
              const SizedBox(height: 4),
              Text(t.settingsTitle, style: const TextStyle(fontSize: 22)),
            ]),
          ),
          _CloseButton(onTap: () => Navigator.of(context).pop()),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 28, pad, 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _SectionLabel(t.appearanceSection),
            const _AppearanceSelector(),

            const _Gap(),
            _SectionLabel(t.serverSection),
            _ServerCard(reachable: serverReachable, onRetry: _checkServer),
            const SizedBox(height: 24),
            StatStrip(columns: wide ? 3 : 1, cells: [
              _StatCell(
                label: t.serverLabel,
                value: switch (serverReachable) { null => '…', true => t.serverActive, false => t.serverDown },
              ),
              _StatCell(label: t.categoryModeFefo, value: t.categoriesCount(_countMode('fefo'))),
              _StatCell(label: t.categoryModeMultiLots, value: t.categoriesCount(_countMode('multi_lots'))),
            ]),

            if (canSuppliers) ...[
              const _Gap(),
              _SectionLabel(t.supplierBook),
              _SupplierBook(key: ValueKey('suppliers-$dataGeneration'), wide: wide),
            ],

            if (canBackup) ...[
              const _Gap(),
              _SectionLabel(t.localBackup),
              const _BackupSection(),
            ],

            if (user.isAdmin) ...[
              const _Gap(),
              _SectionLabel(t.identitySection),
              const _IdentitySection(),
              const _Gap(),
              _SectionLabel(t.dangerZone),
              _DangerZone(onWiped: _onDatabaseWiped),
            ],

            if (canCategories) ...[
              const _Gap(),
              _SectionLabel(t.newCategory),
              _CategoryCreator(onCreated: (c) => _loadCategories(select: c.id)),
              const _Gap(),
              ..._buildCategoryEditor(t, wide),
            ],
          ]),
        ),
      ),
    ]);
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
    if (list.isEmpty) return [Text(t.noCategories, style: const TextStyle(color: kMuted))];

    final selected = list.firstWhere((c) => c.id == selectedCategoryId, orElse: () => list.first);
    return [
      _SectionLabel(t.activeCategory),
      Wrap(spacing: 12, runSpacing: 12, children: [
        for (final c in list)
          _CategoryChip(
            label: c.name,
            selected: c.id == selected.id,
            onTap: () => setState(() => selectedCategoryId = c.id),
          ),
      ]),
      const SizedBox(height: 20),
      // Keyed by id: switching chips gives a fresh editor (fresh draft).
      _CategoryEditor(key: ValueKey(selected.id), category: selected, wide: wide, onSaved: _onCategorySaved),
    ];
  }
}

// ===========================================================================
// Appearance (dark mode wired later)
// ===========================================================================

class _AppearanceSelector extends StatelessWidget {
  const _AppearanceSelector();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    // TODO(dark-mode): replace with a themeModeNotifier (same pattern as
    // localeNotifier) + `darkTheme`/`themeMode` in MaterialApp.
    return _Segmented<ThemeMode>(
      selected: ThemeMode.light,
      onChanged: (_) {},
      options: [
        _SegmentOption(ThemeMode.light, t.themeLight, icon: Icons.light_mode_outlined),
        _SegmentOption(ThemeMode.dark, t.themeDark, icon: Icons.dark_mode_outlined, enabled: false),
      ],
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
            size: 20,
            color: reachable == false ? kDanger : kInk,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              switch (reachable) { null => t.serverChecking, true => t.serverReachable, false => t.serverUnreachable },
              style: const TextStyle(fontSize: 16),
            ),
          ),
          if (reachable == false) ...[
            TextButton(style: _quietButtonStyle(), onPressed: widget.onRetry, child: Text(t.retry.toUpperCase())),
            const SizedBox(width: 8),
          ],
          if (scheme.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(border: Border.all(color: kInk)),
              child: Text(scheme, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 2)),
            ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kMuted))),
              child: const SelectableText(ApiService.baseUrl, style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(width: 16),
          OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: _copy,
            icon: Icon(copied ? Icons.check : Icons.copy_outlined, size: 16),
            label: Text((copied ? t.copied : t.copy).toUpperCase()),
          ),
        ]),
        const SizedBox(height: 16),
        Text(t.serverNetworkHint, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
      ]),
    );
  }
}

// ===========================================================================
// Supplier book
// ===========================================================================

class _SupplierBook extends StatefulWidget {
  const _SupplierBook({super.key, required this.wide});
  final bool wide;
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

    final list = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SupplierTile(
        icon: Icons.add,
        title: t.newSupplier,
        selected: selectedId == null,
        onTap: _busy ? null : () => _select(null),
      ),
      for (final s in suppliers!) ...[
        const SizedBox(height: 8),
        _SupplierTile(
          title: s.name,
          subtitle: s.contact ?? s.phone ?? s.email,
          selected: s.id == selectedId,
          active: s.isActive,
          onTap: _busy ? null : () => _select(s),
        ),
      ],
    ]);

    return widget.wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 220, child: list),
      const SizedBox(width: 24),
      Expanded(child: _buildForm(t)),
    ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      list,
      const SizedBox(height: 16),
      _buildForm(t),
    ]);
  }

  Widget _buildForm(AppLocalizations t) {
    final s = _selected;
    final canSubmit = nameCtrl.text.trim().isNotEmpty && _dirty && !_busy;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s?.name ?? t.newSupplier, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 20),
        _FieldGrid(columns: widget.wide ? 2 : 1, children: [
          _LabeledField(label: t.name, controller: nameCtrl, maxLength: 100, enabled: !_busy),
          _LabeledField(label: t.contact, controller: contactCtrl, maxLength: 100, enabled: !_busy),
          _LabeledField(
            label: t.email, controller: emailCtrl, maxLength: 150, enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
          ),
          _LabeledField(
            label: t.phone, controller: phoneCtrl, maxLength: 20, enabled: !_busy,
            keyboardType: TextInputType.phone,
          ),
        ]),
        _Feedback(error: formError, notice: notice),
        const SizedBox(height: 20),
        _Footer(
          wide: widget.wide,
          message: t.supplierHint,
          actions: [
            if (s != null)
              OutlinedButton(
                // Web: "Désactiver" in danger style, "Réactiver" in neutral style.
                style: (s.isActive
                    ? hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger)
                    : hoverFillStyle())
                    .copyWith(minimumSize: const WidgetStatePropertyAll(Size(0, 48))),
                onPressed: _busy ? null : _toggleActive,
                child: isToggling
                    ? _spinner()
                    : Text((s.isActive ? t.disableLabel : t.reactivateLabel).toUpperCase()),
              ),
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: canSubmit ? _submit : null,
              icon: isSaving ? _spinner(color: Colors.white) : const Icon(Icons.save_outlined, size: 18),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF4F4F2) : Colors.white,
          border: Border.all(color: selected ? kInk : kLine),
        ),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 18, color: kInk), const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: kMuted)),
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
// Local backup
// ===========================================================================

class _BackupSection extends StatefulWidget {
  const _BackupSection();
  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  bool isExporting = false;
  Object? error;
  String? notice;

  static String _two(int n) => n.toString().padLeft(2, '0');

  String _fileName() {
    final raw = (brandingNotifier.value?.displayName ?? '').toLowerCase();
    final slug = raw.replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final now = DateTime.now();
    return '${slug.isEmpty ? 'economat' : slug}-backup-${now.year}-${_two(now.month)}-${_two(now.day)}.json';
  }

  Future<void> _export() async {
    final t = AppLocalizations.of(context)!;
    setState(() {
      isExporting = true;
      error = null;
      notice = null;
    });
    try {
      final backup = await ApiService.buildBackup();
      final bytes = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(backup)));

      // file_picker >= 13: static API, the plugin writes `bytes` itself on every platform.
      final uri = await FilePicker.saveFile(
        dialogTitle: t.exportLabel,
        fileName: _fileName(),
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (uri == null) {
        // Dialog cancelled by the user: not an error.
        if (mounted) setState(() => isExporting = false);
        return;
      }
      if (!mounted) return;
      setState(() {
        isExporting = false;
        notice = t.exportDone;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isExporting = false;
        error = e is ApiException ? e : const ApiException(ApiError.exportFailed);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final style = hoverFillStyle().copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
        style: style,
        onPressed: isExporting ? null : _export,
        icon: isExporting ? _spinner() : const Icon(Icons.download_outlined, size: 18),
        label: Text(t.exportLabel.toUpperCase()),
      ),
      const SizedBox(height: 12),
      // Disabled: the server does not expose an import endpoint yet.
      OutlinedButton.icon(
        style: style,
        onPressed: null,
        icon: const Icon(Icons.upload_outlined, size: 18),
        label: Text(t.restoreLabel.toUpperCase()),
      ),
      const SizedBox(height: 12),
      Text(t.restoreUnavailable, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
      _Feedback(error: error, notice: notice),
    ]);
  }
}

// ===========================================================================
// Identity (branding)
// ===========================================================================

class _IdentitySection extends StatefulWidget {
  const _IdentitySection();
  @override
  State<_IdentitySection> createState() => _IdentitySectionState();
}

class _IdentitySectionState extends State<_IdentitySection> {
  late final ctrl = TextEditingController(text: brandingNotifier.value?.displayName ??  '');
  bool isSaving = false;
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

  /// ApiService.updateBranding updates brandingNotifier: the app bar
  /// (AppShell) and the login screen follow without anything else to do.
  Future<void> _run(Future<void> Function() action, String doneMessage) async {
    setState(() {
      isSaving = true;
      error = null;
      notice = null;
    });
    try {
      await action();
      if (!mounted) return;
      ctrl.text = brandingNotifier.value?.displayName ?? ctrl.text;
      setState(() {
        isSaving = false;
        notice = doneMessage;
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
    return ValueListenableBuilder<Branding?>(
      valueListenable: brandingNotifier,
      builder: (context, brand, _) {
        final typed = ctrl.text.trim();
        final canSave = !isSaving && typed.isNotEmpty && typed != (brand?.displayName ?? '');
        final canRestore = !isSaving && (brand?.isCustom ?? false);
        void save() => _run(() => ApiService.updateBranding(name: typed), t.nameSaved);

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.identityHint, style: const TextStyle(fontSize: 14, color: kMuted, height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                enabled: !isSaving,
                inputFormatters: [LengthLimitingTextInputFormatter(120)],
                decoration: const InputDecoration(filled: true, fillColor: Colors.white),
                onSubmitted: canSave ? (_) => save() : null,
              ),
            ),
            const SizedBox(width: 16),
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: canSave ? save : null,
              icon: isSaving ? _spinner(color: Colors.white) : const Icon(Icons.save_outlined, size: 18),
              label: Text(t.save.toUpperCase()),
            ),
          ]),
          if (brand != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              style: _quietButtonStyle(),
              onPressed: canRestore ? () => _run(() => ApiService.updateBranding(restore: true), t.nameRestored) : null,
              icon: const Icon(Icons.sync, size: 16),
              label: Text(t.restoreDefaultName(brand.defaultName).toUpperCase()),
            ),
          ],
          _Feedback(error: error, notice: notice),
        ]);
      },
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
  bool isWiping = false;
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

  Future<void> _wipe() async {
    final t = AppLocalizations.of(context)!;
    setState(() {
      isWiping = true;
      error = null;
      notice = null;
    });
    try {
      await ApiService.wipeDatabase();
      if (!mounted) return;
      ctrl.clear();
      setState(() {
        isWiping = false;
        notice = t.resetDone;
      });
      widget.onWiped();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isWiping = false;
        error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final armed = ctrl.text == _confirmWord && !isWiping;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.resetDatabaseTitle, style: const TextStyle(fontSize: 20, color: kDanger)),
        const SizedBox(height: 12),
        Text(t.resetDatabaseMessage, style: const TextStyle(fontSize: 14, color: kMuted, height: 1.6)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              enabled: !isWiping,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: t.resetConfirmHint),
            ),
          ),
          const SizedBox(width: 16),
          OutlinedButton.icon(
            style: _dangerSolidStyle(),
            onPressed: armed ? _wipe : null,
            icon: isWiping ? _spinner(color: Colors.white) : const Icon(Icons.delete_outline, size: 18),
            label: Text(t.resetAction.toUpperCase()),
          ),
        ]),
        _Feedback(error: error, notice: notice),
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
            decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: t.categoryNameHint),
            onSubmitted: (_) {
              if (_canAdd) _create();
            },
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          style: solidButtonStyle(),
          onPressed: _canAdd ? _create : null,
          icon: isCreating ? _spinner(color: Colors.white) : const Icon(Icons.add, size: 18),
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
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: selected ? kInk : Colors.white,
        border: Border.all(color: selected ? kInk : kMuted),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2, color: selected ? Colors.white : kInk),
      ),
    ),
  );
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
  static const _defaultSwitchThreshold = 3;

  late CategoryRules saved = widget.category;
  late CategoryRules draft = widget.category;

  late final thresholdCtrl = TextEditingController(text: '${saved.defaultThreshold}');
  late final criticalCtrl = TextEditingController(text: '${saved.criticalThreshold}');
  late final soonCtrl = TextEditingController(text: '${saved.soonExpiresDays}');
  late final switchCtrl = TextEditingController(text: '${saved.switchThreshold ?? _defaultSwitchThreshold}');
  late final autoCtrl = TextEditingController(text: '${saved.autoExpirationDays ?? 0}');

  bool isSaving = false;
  Object? error;

  bool get dirty => !draft.sameRulesAs(saved);

  @override
  void dispose() {
    thresholdCtrl.dispose();
    criticalCtrl.dispose();
    soonCtrl.dispose();
    switchCtrl.dispose();
    autoCtrl.dispose();
    super.dispose();
  }

  void _setMode(String mode) {
    setState(() {
      draft = draft.copyWith(
        mode: mode,
        // Takes what is shown in the field (default 3), so that the draft
        // and the screen stay aligned when going back to multi-lots.
        switchThreshold: mode == 'multi_lots' ? (int.tryParse(switchCtrl.text) ?? _defaultSwitchThreshold) : null,
      );
    });
  }

  Future<void> _save() async {
    setState(() {
      isSaving = true;
      error = null;
    });
    try {
      final updated = await ApiService.updateCategoryRules(draft);
      if (!mounted) return;
      // Normalizes fields left empty (treated as 0) with the server values.
      thresholdCtrl.text = '${updated.defaultThreshold}';
      criticalCtrl.text = '${updated.criticalThreshold}';
      soonCtrl.text = '${updated.soonExpiresDays}';
      if (updated.isMultiLots) switchCtrl.text = '${updated.switchThreshold ?? _defaultSwitchThreshold}';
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

  static String _modeLabel(AppLocalizations t, String mode) => switch (mode) {
    'fefo' => t.modeFefoStrict,
    'multi_lots' => t.categoryModeMultiLots,
    _ => t.categoryModeStandard,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final autoDays = saved.autoExpirationDays;

    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(saved.name, style: const TextStyle(fontSize: 22))),
          // Saved mode (not the draft one), like the mockup.
          Text(
            _modeLabel(t, saved.mode).toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 3, color: kMuted),
          ),
        ]),
        const SizedBox(height: 20),
        FieldLabel(t.managementMode),
        _Segmented<String>(
          height: 48,
          selected: draft.mode,
          onChanged: isSaving ? (_) {} : _setMode,
          options: [
            _SegmentOption('standard', t.categoryModeStandard),
            _SegmentOption('fefo', t.modeFefoStrict),
            _SegmentOption('multi_lots', t.categoryModeMultiLots),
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
                child: Text(t.expiryEnteredAtDelivery, style: TextStyle(fontSize: 13, color: kMuted)),
              ),
            if (draft.isMultiLots)
              _NumberField(
                label: t.switchThreshold,
                controller: switchCtrl,
                enabled: !isSaving,
                onChanged: (v) => setState(() => draft = draft.copyWith(switchThreshold: v)),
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
              icon: isSaving ? _spinner(color: Colors.white) : const Icon(Icons.save_outlined, size: 18),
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
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 3, color: kMuted),
    ),
  );
}

class _Gap extends StatelessWidget {
  const _Gap();
  @override
  Widget build(BuildContext context) => const SizedBox(height: 40);
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
    child: child,
  );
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

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
    const SizedBox(height: 6),
    Text(value, style: const TextStyle(fontSize: 18)),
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
  const _Segmented({required this.options, required this.selected, required this.onChanged, this.height = 56});
  final List<_SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Row(children: [
    for (var i = 0; i < options.length; i++) ...[
      if (i > 0) const SizedBox(width: 12),
      Expanded(child: _segment(options[i])),
    ],
  ]);

  Widget _segment(_SegmentOption<T> o) {
    final isSelected = o.value == selected;
    final fg = isSelected ? Colors.white : (o.enabled ? kMuted : kLine);
    return InkWell(
      onTap: (o.enabled && !isSelected) ? () => onChanged(o.value) : null,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? kInk : Colors.white,
          border: Border.all(color: isSelected ? kInk : kLine),
        ),
        // scaleDown: on a phone, "FEFO STRICT" shrinks instead of overflowing.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (o.icon != null) ...[Icon(o.icon, size: 18, color: fg), const SizedBox(width: 10)],
            Text(
              o.label.toUpperCase(),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2, color: fg),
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
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 20));
      rows.add(Row(crossAxisAlignment: crossAxisAlignment, children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const SizedBox(width: 20),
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
  });
  final String label;
  final TextEditingController controller;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FieldLabel(label),
    TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: [if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
      decoration: const InputDecoration(filled: true, fillColor: Colors.white),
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
        filled: true,
        fillColor: Colors.white,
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
    final text = Text(message, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.4));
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
        style: TextStyle(fontSize: 13, color: error != null ? kDanger : kInk),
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
      Text(t.apiError(error), style: const TextStyle(fontSize: 13, color: kDanger)),
      const SizedBox(height: 10),
      OutlinedButton(style: hoverFillStyle(), onPressed: onRetry, child: Text(t.retry.toUpperCase())),
    ]);
  }
}

Widget _spinner({Color color = kInk}) => SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: color));

ButtonStyle _quietButtonStyle() => TextButton.styleFrom(
  foregroundColor: kInk,
  disabledForegroundColor: kMuted.withValues(alpha: 0.6),
  shape: const RoundedRectangleBorder(),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 2),
);

/// "Reset" button: white/pale red while disarmed, solid red once RESET is typed.
ButtonStyle _dangerSolidStyle() => ButtonStyle(
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
  minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
  shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2)),
  side: WidgetStateProperty.resolveWith((states) => BorderSide(
    color: states.contains(WidgetState.disabled) ? kDanger.withValues(alpha: 0.35) : kDanger,
  )),
  backgroundColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? Colors.white : kDanger),
  foregroundColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? kDanger.withValues(alpha: 0.45) : Colors.white),
);
