import 'package:economat/api/account_labels.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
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
          style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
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
    } else if (users!.isEmpty) {
      body = Center(child: Text(t.noAccounts, style: TextStyle(color: kMuted)));
    } else {
      body = ListView.separated(
        padding: SidePanel.bodyPadding,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemCount: users!.length,
        itemBuilder: (_, i) {
          final u = users![i];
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
      // (this matches the observed behavior: Agent -> Manager
      // automatically re-enables the 8 default permissions; it is not a merge).
      customPermissions = Set.from(kRoleDefaultPermissions[newRole] ?? const []);
    });
    _persist();
  }

  void _onPermissionToggled(String key) {
    setState(() {
      if (!customPermissions.add(key)) customPermissions.remove(key);
    });
    _persist();
  }

  /// Same payloads as the web (stock-service.ts updateUserStatus): `is_active`
  /// travels with the status, because login and the token check read it.
  Future<void> _setStatus(String status) async {
    setState(() {
      isBusy = true;
      rowError = null;
    });
    try {
      // to_restore: not disabled, only waiting for its owner's new password.
      final updated = await ApiService.updateUser(widget.user.id, status: status, isActive: status != 'disabled' && status != 'rejected');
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

  /// A restored account that never got a password can't be made active: its
  /// owner first chooses one at login (to_restore), then you confirm it.
  String get _activeOrNewPassword => widget.user.hasPassword ? 'active' : 'to_restore';

  Future<void> _approve() => _setStatus(_activeOrNewPassword);

  Future<void> _toggleActive() => _setStatus(widget.user.status == 'disabled' ? _activeOrNewPassword : 'disabled');

  /// Restored account whose owner chose a password that isn't really theirs
  /// (or someone else's): erased, the real person chooses again.
  Future<void> _refuseRestored() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.refuseRestoredTitle, message: t.refuseRestoredMessage(widget.user.name), confirmLabel: t.refuseLabel);
    if (!confirmed) return;
    await _setStatus('to_restore');
  }

  /// Forgotten password: erases it and closes the session; the person
  /// chooses a new one at sign-in, then you confirm it here.
  Future<void> _askNewPassword() async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await _confirmDialog(context, title: t.askNewPasswordTitle, message: t.askNewPasswordMessage(widget.user.name), confirmLabel: t.askNewPasswordLabel);
    if (!confirmed) return;
    await _setStatus('to_restore');
  }

  /// Web parity: a refused request is kept as "rejected" (not deleted), so the
  /// person gets "Account refused" at login instead of being able to re-apply.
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
    // A refused request can be reconsidered: it gets "Approve" instead of
    // "Disable" (it was never active).
    final isRejected = u.status == 'rejected';
    final isDisabled = u.status == 'disabled';
    // Accounts restore: no password yet / new password to confirm.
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
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UserAvatar(photoUrl: u.photoUrl, initials: initialsOf(u.name), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.7)),
              const SizedBox(height: 2),
              Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.8, color: kMuted)),
            ]),
          ),
          const SizedBox(width: 12),
          // Web: pending = ink chip (status-low), others = quiet chip.
          AppChip(statusLabel(t, u.status), strong: u.awaitsAdmin),
        ]),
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
                // Also for restored admins: someone has to confirm them.
                FilledButton(style: solidButtonStyle(), onPressed: isBusy ? null : _approve, child: Text(t.confirmIdentityLabel.toUpperCase())),
                OutlinedButton(style: danger, onPressed: isBusy ? null : _refuseRestored, child: Text(t.refuseLabel.toUpperCase())),
              ] else if (isRejected)
                FilledButton(style: solidButtonStyle(), onPressed: isBusy ? null : _approve, child: Text(t.approveLabel.toUpperCase()))
              else if (!isToRestore)
                  OutlinedButton(
                    style: hoverFillStyle(),
                    onPressed: (isBusy || widget.isSelf || isAdminRow) ? null : _toggleActive,
                    child: Text((isDisabled ? t.reactivateLabel : t.disableLabel).toUpperCase()),
                  ),
              if (u.status == 'active' && !widget.isSelf)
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
        else
          _PermissionGrid(selected: permissions, enabled: !isBusy, onToggled: onPermissionToggled),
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
    return InkWell(
      onTap: enabled ? () => onToggled(key) : null,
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
            if (checked) Icon(Icons.check, size: 13, color: kOnInk),
          ]),
        ),
      ),
    );
  }
}