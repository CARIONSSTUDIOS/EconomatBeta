import 'package:economat/api/account_labels.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/permission_labels.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/components/widgets/side_panel.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Web: UsersPanel uses the wide panel.
Future<void> showAccountsPanel(BuildContext context) =>
    showSidePanel(context, label: 'Accounts', wide: true, builder: (_) => const _AccountsPanel());

Future<bool> _confirmDialog(
    BuildContext context, {
      required String title,
      required String message,
      required String confirmLabel,
      bool danger = true,
    }
    ) async {
  final t = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(style: ghostButtonStyle(), onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.cancel.toUpperCase())),
        OutlinedButton(
          style: danger ? hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger) : hoverFillStyle(),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel.toUpperCase()),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _AccountsPanel extends StatefulWidget {
  const _AccountsPanel();
  @override
  State<_AccountsPanel> createState() => _AccountsPanelState();
}

class _AccountsPanelState extends State<_AccountsPanel> {
  List<ManagedUser>? users;
  Object? error;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => isLoading = true);
    try {
      final list = await ApiService.getUsers();
      if (!mounted) return;
      pendingAccountsNotifier.value = list.where((u) => u.awaitsAdmin).length;
      setState(() {
        users = list;
        error = null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e;
        isLoading = false;
      });
    }
  }

  void _onRowUpdated(ManagedUser updated) {
    setState(() => users = [for (final u in users!) if (u.id == updated.id) updated else u]);
    pendingAccountsNotifier.value = users!.where((u) => u.awaitsAdmin).length;
  }

  void _onRowRemoved(int id) {
    setState(() => users = [for (final u in users!) if (u.id != id) u]);
    pendingAccountsNotifier.value = users!.where((u) => u.awaitsAdmin).length;
  }

  Future<void> _createAccount() async {
    final created = await showDialog<ManagedUser>(context: context, builder: (_) => const _NewAccountDialog());
    if (created != null && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final count = users?.length ?? 0;
    final selfId = sessionController.value?.user.id;

    final Widget body;
    if (isLoading && users == null) {
      body = Center(child: CircularProgressIndicator(color: kInk));
    } else if (error != null && users == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.apiError(error!), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(style: hoverFillStyle(), onPressed: _load, child: Text(t.retry.toUpperCase())),
          ]),
        ),
      );
    } else {
      body = ListView.separated(
        padding: SidePanel.bodyPadding,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        // The first line is the "New account" button.
        itemCount: users!.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: _createAccount,
                icon: const Icon(Icons.person_add_alt_outlined, size: 14),
                label: Text(t.newAccount.toUpperCase()),
              ),
            );
          }
          final u = users![i - 1];
          return _AccountRow(
            key: ValueKey(u.id),
            user: u,
            isSelf: u.id == selfId,
            onUpdated: _onRowUpdated,
            onRemoved: _onRowRemoved,
          );
        },
      );
    }

    return SidePanel(
      eyebrow: t.accountsEyebrow,
      title: t.accountsTitle,
      meta: t.accountsCount(count),
      child: body,
    );
  }
}

class _AccountRow extends StatefulWidget {
  const _AccountRow({
    super.key, required this.user, required this.isSelf,
    required this.onUpdated, required this.onRemoved,
  });

  final ManagedUser user;
  final bool isSelf;
  final ValueChanged<ManagedUser> onUpdated;
  final ValueChanged<int> onRemoved;

  @override
  State<_AccountRow> createState() => _AccountRowState();
}

class _AccountRowState extends State<_AccountRow> {
  bool expanded = false;
  bool isBusy = false;
  Object? rowError;
  late String selectedRole = widget.user.role;
  late Set<String> customPermissions = widget.user.effectivePermissions.toSet();

  /// The parent sends the server's version after each save: start again from
  /// it (it is the truth, e.g. if the server normalised the permissions).
  @override
  void didUpdateWidget(covariant _AccountRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isBusy && oldWidget.user != widget.user) {
      selectedRole = widget.user.role;
      customPermissions = widget.user.effectivePermissions.toSet();
    }
  }

  Future<void> _persist() async {
    setState(() {
      isBusy = true;
      rowError = null;
    });
    try {
      final updated = await ApiService.updateUser(widget.user.id, role: selectedRole, permissions: customPermissions.toList());
      if (!mounted) return;
      setState(() => isBusy = false);
      widget.onUpdated(updated);
    } catch (e) {
      if (!mounted) return;
      // The change was refused: put back what the server has.
      setState(() {
        isBusy = false;
        rowError = e;
        selectedRole = widget.user.role;
        customPermissions = widget.user.effectivePermissions.toSet();
      });
    }
  }

  void _onRoleChanged(String? newRole) {
    if (newRole == null || newRole == selectedRole) return;
    setState(() {
      selectedRole = newRole;
      // Changing roles resets permissions to the new role's defaults
      // (Agent -> Manager enables the manager's defaults; it is not a merge).
      customPermissions = Set.from(kRoleDefaultPermissions[newRole] ?? const []);
    });
    _persist();
  }

  void _onPermissionToggled(String key) {
    if (!canToggleRight(customPermissions, key)) return;
    setState(() {
      if (!customPermissions.add(key)) {
        customPermissions.remove(key);
      } else if (key == 'validate_deliveries') {
        customPermissions.add('view_prices');
      }
    });
    _persist();
  }

  /// The server only allows some moves (accounts/views.py, _TRANSITIONS): the
  /// buttons below offer exactly those.
  Future<void> _setStatus(String status) async {
    setState(() {
      isBusy = true;
      rowError = null;
    });
    try {
      final updated = await ApiService.updateUser(widget.user.id, status: status);
      if (!mounted) return;
      setState(() => isBusy = false);
      widget.onUpdated(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        rowError = e;
      });
    }
  }

  /// An account that never got a password can't be made active: its owner
  /// first chooses one at login (to_restore), then you confirm it.
  String get _activeOrNewPassword => widget.user.hasPassword ? 'active' : 'to_restore';

  Future<void> _approve() => _setStatus('active');

  Future<void> _toggleActive() => _setStatus(widget.user.status == 'disabled' ? _activeOrNewPassword : 'disabled');

  /// Whoever chose the password gets the account, so the admin is asked to
  /// check it really was this person.
  Future<void> _confirmIdentity() async {
    final t = AppLocalizations.of(context)!;
    final u = widget.user;
    final confirmed = await _confirmDialog(
      context,
      title: t.confirmIdentityTitle,
      message: u.role == 'admin' ? t.confirmIdentityAdminMessage(u.name) : t.confirmIdentityMessage(u.name),
      confirmLabel: t.confirmIdentityLabel,
      danger: false,
    );
    if (!confirmed) return;
    await _setStatus('active');
  }

  /// The chosen password isn't really theirs: erased, the real person chooses
  /// again.
  Future<void> _refuseRestored() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.refuseRestoredTitle, message: t.refuseRestoredMessage(widget.user.name), confirmLabel: t.refuseLabel);
    if (!confirmed) return;
    await _setStatus('to_restore');
  }

  /// Forgotten password (or a refused request reconsidered): erases the
  /// password and closes the session; the person chooses a new one at sign-in,
  /// then you confirm it here.
  Future<void> _askNewPassword() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.askNewPasswordTitle, message: t.askNewPasswordMessage(widget.user.name), confirmLabel: t.askNewPasswordLabel);
    if (!confirmed) return;
    await _setStatus('to_restore');
  }

  /// A refused request is kept as "rejected" (not deleted), so the person gets
  /// "Account refused" at login instead of being able to apply again.
  Future<void> _refuse() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.refuseAccountTitle, message: t.refuseAccountMessage(widget.user.name), confirmLabel: t.refuseLabel);
    if (!confirmed) return;
    await _setStatus('rejected');
  }

  Future<void> _deleteWithConfirm() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.deleteAccountTitle, message: t.deleteAccountMessage(widget.user.name), confirmLabel: t.genericDelete);
    if (!confirmed) return;
    await _delete();
  }

  Future<void> _delete() async {
    setState(() {
      isBusy = true;
      rowError = null;
    });
    try {
      await ApiService.deleteUser(widget.user.id);
      if (!mounted) return;
      widget.onRemoved(widget.user.id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        rowError = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final u = widget.user;
    final isPending = u.status == 'pending';
    // A refused request can be reconsidered through "New password" (the
    // server doesn't allow going straight to active).
    final isRejected = u.status == 'rejected';
    final isDisabled = u.status == 'disabled';
    final isActive = u.status == 'active';
    // No password yet / chosen password to confirm.
    final isToRestore = u.status == 'to_restore';
    final isRestored = u.status == 'restored';
    // Web parity: admin accounts keep full access; their status and role
    // can't be changed from here (prevents locking every admin out).
    final isAdminRow = u.role == 'admin';

    final danger = hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger);

    // Web `.card p-4`: identity + status chip, then "role · N rights" and the
    // small buttons (wrapping), then the rights editor when expanded.
    return Container(
      decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, constraints) {
          // Web: pending = ink chip (status-low), others = quiet chip.
          final chip = AppChip(statusLabel(t, u.status), strong: u.awaitsAdmin);
          // The two password statuses are too long to sit beside a name on a
          // phone: they go under it.
          final chipBelow = (isToRestore || isRestored) && constraints.maxWidth < 420;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            UserAvatar(userId: u.id, photoEtag: u.photoEtag, initials: initialsOf(u.name), size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
                const SizedBox(height: 2),
                Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.8, color: kMuted)),
                if (chipBelow) ...[const SizedBox(height: 8), chip],
              ]),
            ),
            if (!chipBelow) ...[
              const SizedBox(width: 12),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 210), child: chip),
            ],
          ]);
        }),
        if (isRestored && u.passwordSetAt != null) ...[
          const SizedBox(height: 10),
          Text(t.passwordChosenAt(DateFormat.yMMMd(t.localeName).add_Hm().format(u.passwordSetAt!)),
              style: TextStyle(fontSize: 11.8, color: kInkSoft, height: 1.5)),
        ] else if (isToRestore) ...[
          const SizedBox(height: 10),
          Text(t.waitingForPasswordNote, style: TextStyle(fontSize: 11.8, color: kMuted, height: 1.5)),
        ],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Text('${roleLabel(t, u.role)} · ${t.rightsCount(u.effectivePermissions.length)}',
                style: TextStyle(fontSize: 11.8, color: kMuted)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(
                style: hoverFillStyle(),
                onPressed: isBusy ? null : () => setState(() => expanded = !expanded),
                child: Text((expanded ? t.closeLabel : t.rights).toUpperCase()),
              ),
              if (isPending) ...[
                FilledButton(style: solidButtonStyle(), onPressed: isBusy ? null : _approve, child: Text(t.approveLabel.toUpperCase())),
                OutlinedButton(style: danger, onPressed: isBusy ? null : _refuse, child: Text(t.refuseLabel.toUpperCase())),
              ] else if (isRestored) ...[
                // Also for admins: someone has to confirm them.
                FilledButton(style: solidButtonStyle(), onPressed: isBusy ? null : _confirmIdentity, child: Text(t.confirmIdentityLabel.toUpperCase())),
                OutlinedButton(style: danger, onPressed: isBusy ? null : _refuseRestored, child: Text(t.refuseLabel.toUpperCase())),
              ] else if (isActive || isDisabled)
                OutlinedButton(
                  style: hoverFillStyle(),
                  onPressed: (isBusy || widget.isSelf || (isAdminRow && isActive)) ? null : _toggleActive,
                  child: Text((isDisabled ? t.reactivateLabel : t.disableLabel).toUpperCase()),
                ),
              if ((isActive && !widget.isSelf) || isRejected)
                OutlinedButton(
                  style: hoverFillStyle(),
                  onPressed: isBusy ? null : _askNewPassword,
                  child: Text(t.askNewPasswordLabel.toUpperCase()),
                ),
              if (!widget.isSelf)
                OutlinedButton.icon(
                  style: danger,
                  onPressed: isBusy ? null : _deleteWithConfirm,
                  icon: const Icon(Icons.delete_outline, size: 13),
                  label: Text(t.genericDelete.toUpperCase()),
                ),
            ]),
          ],
        ),
        if (rowError != null) ...[
          const SizedBox(height: 8),
          Text(t.apiError(rowError!), style: TextStyle(fontSize: 12, color: kDanger)),
        ],
        if (expanded) ...[
          const SizedBox(height: 12),
          const Rule(),
          const SizedBox(height: 12),
          _RightsEditor(
            role: selectedRole,
            permissions: customPermissions,
            isBusy: isBusy || isAdminRow,
            onRoleChanged: _onRoleChanged,
            onPermissionToggled: _onPermissionToggled,
          ),
        ],
      ]),
    );
  }
}

class _RightsEditor extends StatelessWidget {
  const _RightsEditor({
    required this.role, required this.permissions, required this.isBusy,
    required this.onRoleChanged, required this.onPermissionToggled,
  });
  final String role;
  final Set<String> permissions;
  final bool isBusy;
  final ValueChanged<String?> onRoleChanged;
  final ValueChanged<String> onPermissionToggled;

  static const _roleOptions = ['admin', 'econome', 'cook'];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isAdminRole = role == 'admin';

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 440; // web sm:grid-cols-[160px_1fr]

      final roleField = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldLabel(t.role),
        Container(
          width: wide ? 160 : double.infinity,
          height: 42,
          decoration: BoxDecoration(border: Border.all(color: kLineStrong)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: role,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, size: 18),
              items: _roleOptions.map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(t, r)))).toList(),
              onChanged: isBusy ? null : onRoleChanged,
            ),
          ),
        ),
      ]);

      final permsField = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldLabel(t.customPermissions),
        if (isAdminRole)
          Text(t.adminFullAccessNote, style: TextStyle(fontSize: 11.5, color: kMuted))
        else ...[
          _PermissionGrid(selected: permissions, enabled: !isBusy, onToggled: onPermissionToggled),
          if (permissions.length == 1) ...[
            const SizedBox(height: 8),
            Text(t.lastRightNote, style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.5)),
          ],
          if (permissions.contains('validate_deliveries')) ...[
            const SizedBox(height: 8),
            Text(t.pricesImpliedNote, style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.5)),
          ],
        ],
      ]);
      if (wide) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          roleField,
          const SizedBox(width: 12),
          Expanded(child: permsField),
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [roleField, const SizedBox(height: 12), permsField]);
    });
  }
}

/// Whether the admin may tick or untick [key], given the ticked rights.
/// - The last one stays: the server reads an empty list as "the role's
///   defaults", so unticking everything would give rights back.
/// - `view_prices` stays while `validate_deliveries` is ticked: the server
///   adds it anyway.
bool canToggleRight(Set<String> selected, String key) {
  if (!selected.contains(key)) return true;
  if (selected.length == 1) return false;
  return !(key == 'view_prices' && selected.contains('validate_deliveries'));
}

/// Web permission toggles: 36 px bordered buttons, ink when on, 2 columns from 640 px.
class _PermissionGrid extends StatelessWidget {
  const _PermissionGrid({required this.selected, required this.enabled, required this.onToggled});
  final Set<String> selected;
  final bool enabled;
  final ValueChanged<String> onToggled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 320 ? 2 : 1;
      final itemWidth = (constraints.maxWidth - (columns - 1) * 6) / columns;
      return Wrap(spacing: 6, runSpacing: 6, children: [
        for (final key in kAllAppPermissions) SizedBox(width: itemWidth, child: _chip(context, key)),
      ]);
    });
  }

  Widget _chip(BuildContext context, String key) {
    final t = AppLocalizations.of(context)!;
    final checked = selected.contains(key);
    final locked = !canToggleRight(selected, key);
    return InkWell(
      onTap: enabled && !locked ? () => onToggled(key) : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: checked ? kInk : null, border: Border.all(color: checked ? kInk : kLine)),
          child: Row(children: [
            Expanded(
              child: Text(permissionLabel(t, key), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.2, color: checked ? kOnInk : kInkSoft)),
            ),
            if (checked) Icon(locked ? Icons.lock_outline : Icons.check, size: 13, color: kOnInk),
          ]),
        ),
      ),
    );
  }
}
/// New account, without a password: its owner chooses it at their first
/// sign-in, then an admin confirms it here.
class _NewAccountDialog extends StatefulWidget {
  const _NewAccountDialog();
  @override
  State<_NewAccountDialog> createState() => _NewAccountDialogState();
}

class _NewAccountDialogState extends State<_NewAccountDialog> {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  String role = 'cook';
  bool isSaving = false;
  Object? error;

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (isSaving) return;
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    if (name.isEmpty || email.isEmpty) {
      setState(() => error = const ApiException(ApiError.emptyFields));
      return;
    }
    setState(() {
      isSaving = true;
      error = null;
    });
    try {
      final created = await ApiService.createUser(name: name, email: email, role: role);
      if (!mounted) return;
      Navigator.of(context).pop(created);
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
    return AlertDialog(
      shape: const RoundedRectangleBorder(),
      title: Text(t.newAccount),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.newAccountNote, style: TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
          const SizedBox(height: 16),
          FieldLabel(t.name),
          TextField(controller: nameCtrl, enabled: !isSaving, autofocus: true, textInputAction: TextInputAction.next),
          const SizedBox(height: 12),
          FieldLabel(t.email),
          TextField(
            controller: emailCtrl,
            enabled: !isSaving,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            onSubmitted: (_) => _create(),
          ),
          const SizedBox(height: 12),
          FieldLabel(t.role),
          DropdownButtonFormField<String>(
            initialValue: role,
            isExpanded: true,
            decoration: const InputDecoration(),
            items: [
              for (final r in _RightsEditor._roleOptions) DropdownMenuItem(value: r, child: Text(roleLabel(t, r))),
            ],
            onChanged: isSaving ? null : (v) => setState(() => role = v ?? role),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(t.apiError(error!), style: TextStyle(fontSize: 12.5, color: kDanger)),
          ],
        ]),
      ),
      actions: [
        TextButton(
          style: ghostButtonStyle(),
          onPressed: isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(t.cancel.toUpperCase()),
        ),
        FilledButton(
          style: solidButtonStyle(),
          onPressed: isSaving ? null : _create,
          child: Text(t.create.toUpperCase()),
        ),
      ],
    );
  }
}