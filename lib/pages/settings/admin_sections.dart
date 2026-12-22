import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/components/widgets/alert_labels.dart';
import 'package:economat/components/widgets/dialogs.dart';
import 'package:economat/components/widgets/fields.dart';
import 'package:economat/components/widgets/menu_select.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// kovo's admin sections, drawn like the web's settings: support access, the
/// audit log and the activated devices.

Widget _loading() => Padding(padding: const EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: kInk)));

Widget _retry(BuildContext context, Object error, VoidCallback onRetry) {
  final t = AppLocalizations.of(context)!;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FormMessage(t.apiError(error), isError: true),
    const SizedBox(height: 8),
    OutlinedButton(style: hoverFillStyle(), onPressed: onRetry, child: Text(t.retry.toUpperCase())),
  ]);
}

// ---------------------------------------------------------------- support

class SupportAccessSection extends StatefulWidget {
  const SupportAccessSection({super.key});
  @override
  State<SupportAccessSection> createState() => _SupportAccessSectionState();
}

class _SupportAccessSectionState extends State<SupportAccessSection> {
  SupportAccess? access;
  Object? loadError;
  Object? error;
  bool busy = false;
  final reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loadError = null);
    try {
      final settings = await ApiService.getSettings();
      if (mounted) setState(() => access = settings.support);
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  Future<void> _change(Future<SupportAccess> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await action();
      if (mounted) {
        setState(() {
          access = result;
          reason.clear();
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final current = access;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.supportSection),
      const SizedBox(height: 12),
      if (current == null)
        loadError == null ? _loading() : _retry(context, loadError!, _load)
      else
        WebCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t.supportHint, style: TextStyle(fontSize: 12.5, height: 1.6, color: kMuted)),
            const SizedBox(height: 12),
            Text(
              current.open && current.until != null
                  ? t.supportOpenUntil(formatDayTime(context, current.until!))
                  : t.supportClosed,
              style: const TextStyle(fontSize: 14),
            ),
            if (current.open && current.reason.isNotEmpty)
              Text(current.reason, style: TextStyle(fontSize: 12.5, color: kMuted)),
            const SizedBox(height: 12),
            if (current.open)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  style: hoverFillStyle(),
                  onPressed: busy ? null : () => _change(ApiService.closeSupportAccess),
                  child: Text(t.supportClose.toUpperCase()),
                ),
              )
            else ...[
              TextField(controller: reason, maxLength: 200, style: const TextStyle(fontSize: 14.4), decoration: InputDecoration(hintText: t.supportReason)),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  style: hoverFillStyle(),
                  onPressed: busy ? null : () => _change(() => ApiService.openSupportAccess(reason.text)),
                  child: Text(t.supportOpen.toUpperCase()),
                ),
              ),
            ],
            if (error != null) ...[const SizedBox(height: 8), FormMessage(t.apiError(error!), isError: true)],
          ]),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ audit

String auditActionLabel(AppLocalizations t, String action) => switch (action) {
  'account.created' => t.auditAccountCreated,
  'account.deleted' => t.auditAccountDeleted,
  'account.rights_changed' => t.auditAccountRights,
  'account.role_changed' => t.auditAccountRole,
  'account.profile_changed' => t.auditAccountProfile,
  'account.photo_removed' => t.auditAccountPhoto,
  'account.admin_recovered' => t.auditAccountRecovered,
  'settings.changed' => t.auditSettingsChanged,
  'device.enrolled' => t.auditDeviceEnrolled,
  'device.renamed' => t.auditDeviceRenamed,
  'device.revoked' => t.auditDeviceRevoked,
  'backup.accounts_exported' => t.auditBackupAccountsExport,
  'backup.accounts_restored' => t.auditBackupAccountsRestore,
  'backup.data_exported' => t.auditBackupDataExport,
  'backup.data_restored' => t.auditBackupDataRestore,
  'backup.nightly_exported' => t.auditBackupNightly,
  'support.access_opened' => t.auditSupportOpened,
  'support.access_closed' => t.auditSupportClosed,
  'support.session_started' => t.auditSupportStarted,
  'support.session_ended' => t.auditSupportEnded,
  'system.reset' => t.auditReset,
  _ when action.startsWith('account.') => t.auditAccountStatus,
  _ when action.startsWith('owner.') => t.auditOwner,
  _ => action,
};

/// Opened on demand: the log can be long.
class AuditSection extends StatefulWidget {
  const AuditSection({super.key});
  @override
  State<AuditSection> createState() => _AuditSectionState();
}

class _AuditSectionState extends State<AuditSection> {
  bool open = false;
  final rows = <AuditEntry>[];
  String action = '';
  DateTime? from;
  DateTime? to;
  int page = 0;
  bool hasNext = false;
  bool loading = false;
  Object? error;
  int _load = 0;

  Future<void> _fetch({bool more = false}) async {
    final load = ++_load;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final next = more ? page + 1 : 1;
      final result = await ApiService.getAudit(action: action, from: from, to: to, page: next);
      if (!mounted || load != _load) return;
      setState(() {
        if (!more) rows.clear();
        rows.addAll(result.rows);
        hasNext = result.hasNext;
        page = next;
        loading = false;
      });
    } catch (e) {
      if (!mounted || load != _load) return;
      setState(() {
        error = e;
        loading = false;
      });
    }
  }

  void _filter(VoidCallback change) {
    setState(change);
    _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final today = restaurantNotifier.value?.today ?? DateTime.now();
    final muted = TextStyle(fontSize: 11.5, color: kMuted);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.auditSection),
      const SizedBox(height: 12),
      WebCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.auditHint, style: TextStyle(fontSize: 12.5, height: 1.6, color: kMuted)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              style: hoverFillStyle(),
              onPressed: () {
                setState(() => open = !open);
                if (open) _fetch();
              },
              child: Text((open ? t.auditHide : t.auditShow).toUpperCase()),
            ),
          ),
          if (open) ...[
            const SizedBox(height: 16),
            FieldGrid(columns: 3, minWidth: 150, children: [
              LabeledField(
                label: t.typeLabel,
                child: MenuSelect<String>(
                  value: action,
                  options: [
                    (value: '', label: t.auditAll),
                    (value: 'account.', label: t.auditAccounts),
                    (value: 'settings.', label: t.auditSettings),
                    (value: 'device.', label: t.auditDevices),
                    (value: 'backup.', label: t.auditBackups),
                    (value: 'support.', label: t.auditSupport),
                    (value: 'system.', label: t.auditSystem),
                  ],
                  onChanged: (v) => _filter(() => action = v),
                ),
              ),
              LabeledField(
                label: t.fromLabel,
                child: DateField(value: from, today: today, lastDate: to, clearable: true, onChanged: (v) => _filter(() => from = v)),
              ),
              LabeledField(
                label: t.toLabel,
                child: DateField(value: to, today: today, firstDate: from, clearable: true, onChanged: (v) => _filter(() => to = v)),
              ),
            ]),
            const SizedBox(height: 12),
            if (error != null)
              _retry(context, error!, _fetch)
            else if (rows.isEmpty)
              loading ? _loading() : Text(t.auditEmpty, style: muted)
            else
              for (var i = 0; i < rows.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      [auditActionLabel(t, rows[i].action), if (rows[i].target.isNotEmpty) rows[i].target].join(' · '),
                      style: const TextStyle(fontSize: 13.6),
                    ),
                    Text(
                      '${formatDay(context, rows[i].at)}, ${formatDayTime(context, rows[i].at).split(', ').last} · ${rows[i].actor}',
                      style: muted,
                    ),
                  ]),
                ),
            if (hasNext) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  style: ghostButtonStyle(),
                  onPressed: loading ? null : () => _fetch(more: true),
                  child: Text(t.loadMore.toUpperCase()),
                ),
              ),
            ],
          ],
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- devices

class DevicesSection extends StatefulWidget {
  const DevicesSection({super.key});
  @override
  State<DevicesSection> createState() => _DevicesSectionState();
}

class _DevicesSectionState extends State<DevicesSection> {
  List<Device>? devices;
  bool showRevoked = false;
  Object? loadError;
  Object? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ApiService.getDevices(includeRevoked: showRevoked);
      if (mounted) {
        setState(() {
          devices = list;
          loadError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  Future<void> _change(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      await _load();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _rename(Device device) async {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: device.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text(t.deviceNameTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(context).pop(), child: Text(t.cancel.toUpperCase())),
          OutlinedButton(style: hoverFillStyle(), onPressed: () => Navigator.of(context).pop(controller.text), child: Text(t.save.toUpperCase())),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (name == null || name.trim().isEmpty || name.trim() == device.name || !mounted) return;
    await _change(() => ApiService.renameDevice(device.id, name));
  }

  Future<void> _revoke(Device device) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await confirmDialog(context,
        title: t.revokeTitle, message: t.revokeMessage(device.name), confirmLabel: t.revokeAction);
    if (!confirmed || !mounted) return;
    await _change(() => ApiService.revokeDevice(device.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final list = devices;
    final muted = TextStyle(fontSize: 11.5, color: kMuted);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Eyebrow(t.devicesSection),
      const SizedBox(height: 8),
      Text(t.devicesHint, style: TextStyle(fontSize: 12.5, height: 1.6, color: kMuted)),
      const SizedBox(height: 12),
      if (list == null)
        loadError == null ? _loading() : _retry(context, loadError!, _load)
      else ...[
        if (list.isEmpty) Text(t.noDevice, style: muted),
        for (final device in list) ...[
          WebCard(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(device.name, style: TextStyle(fontSize: 14.7, color: device.revokedAt == null ? kInk : kMuted)),
                    Text([device.platform, device.appVersion].where((s) => s.isNotEmpty).join(' · '), style: muted),
                    Text(
                      [
                        if (device.enrolledAt != null) t.enrolledOn(formatDay(context, device.enrolledAt!)),
                        device.lastSeenAt == null ? t.neverSeen : t.lastSeen(formatDayTime(context, device.lastSeenAt!)),
                      ].join(' · '),
                      style: muted,
                    ),
                    if (device.signedIn.isNotEmpty) Text(t.signedInNames(device.signedIn.join(', ')), style: muted),
                    if (device.revokedAt != null)
                      Text(t.revokedOn(formatDay(context, device.revokedAt!), device.revokedBy), style: muted),
                  ]),
                ),
                if (device.revokedAt == null)
                  Wrap(spacing: 8, children: [
                    TextButton(style: ghostButtonStyle(), onPressed: busy ? null : () => _rename(device), child: Text(t.renameAction.toUpperCase())),
                    OutlinedButton(
                      style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
                      onPressed: busy ? null : () => _revoke(device),
                      child: Text(t.revokeAction.toUpperCase()),
                    ),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: ghostButtonStyle(),
            onPressed: () {
              setState(() => showRevoked = !showRevoked);
              _load();
            },
            child: Text((showRevoked ? '✓ ${t.showRevoked}' : t.showRevoked).toUpperCase()),
          ),
        ),
      ],
      if (error != null) ...[const SizedBox(height: 8), FormMessage(t.apiError(error!), isError: true)],
    ]);
  }
}