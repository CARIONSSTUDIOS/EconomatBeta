import 'dart:ui';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/account_models.dart';
import 'package:economat/api/permission_labels.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

Future<void> showAccountsPanel(BuildContext context) {
  return showGeneralDialog(
    context: context,
    barrierLabel: 'Accounts',
    barrierColor: Colors.black.withAlpha(90),
    barrierDismissible: true, // enables Esc (the tap-outside is handled by the panel)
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
          const _AccountsPanel(),
        ],
      );
    },
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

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
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.cancel.toUpperCase())),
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
      setState(() {
        users = list;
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

  void _onRowUpdated(ManagedUser updated) {
    setState(() => users = [for (final u in users!) if (u.id == updated.id) updated else u]);
  }

  void _onRowRemoved(int id) {
    setState(() => users = [for (final u in users!) if (u.id != id) u]);
  }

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
            color: Colors.white,
            child: SizedBox(
              width: wide ? 560 : constraints.maxWidth,
              height: constraints.maxHeight,
              child: SafeArea(child: _buildContent(context)),
            ),
          ),
        ),
      ]);
    });
  }

  Widget _buildContent(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final count = users?.length ?? 0;
    final selfId = sessionController.value?.user.id;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.accountsEyebrow.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)),
              const SizedBox(height: 4),
              Text(t.accountsTitle, style: const TextStyle(fontSize: 22)),
            ]),
          ),
          Text(t.accountsCount(count).toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1, color: kMuted)),
          const SizedBox(width: 8),
          _CloseButton(onTap: () => Navigator.of(context).pop()),
        ]),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: isLoading && users == null
            ? const Center(child: CircularProgressIndicator())
            : (error != null && users == null)
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(t.apiError(error!), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _load, child: Text(t.retry)),
            ]),
          ),
        )
            : users!.isEmpty
            ? Center(child: Text(t.noAccounts, style: const TextStyle(color: kMuted)))
            : ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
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
        ),
      ),
    ]);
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

  String _roleLabel(AppLocalizations t, String role) => switch(role) {
    'admin' => t.roleAdmin,
    'econome' => t.roleSteward,
    'cook' => t.roleCook,
    _ => role,
  };

  String _statusLabel(AppLocalizations t, String status) => switch(status) {
    'active' => t.statusActive,
    'pending' => t.statusPending,
    'rejected' => t.statusRejected,
    'disabled' => t.statusDisabled,
    _ => status,
  };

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
      setState(() {
        isBusy = false;
        rowError = e;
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
      final updated = await ApiService.updateUser(widget.user.id, status: status, isActive: status == 'active');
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

  Future<void> _approve() => _setStatus('active');

  Future<void> _toggleActive() => _setStatus(widget.user.status == 'disabled' ? 'active' : 'disabled');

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
    final isDisabled = u.status == 'disabled';
    // Web parity: admin accounts keep full access; their status and role
    // can't be changed from here (prevents locking every admin out).
    final isAdminRow = u.role == 'admin';

    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UserAvatar(photoUrl: u.photoUrl, initials: initialsOf(u.name), size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              Text(u.email, style: const TextStyle(fontSize: 13, color: kMuted)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: kInk)),
            child: Text(_statusLabel(t, u.status).toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1)),
          ),
        ]),
        const SizedBox(height: 12),
        Text('${_roleLabel(t, u.role)} · ${t.rightsCount(u.effectivePermissions.length)}', style: const TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: isBusy ? null : () => setState(() => expanded = !expanded),
            label: Text((expanded ? t.closeLabel : t.rights).toUpperCase()),
            icon: Icon(expanded ? Icons.keyboard_arrow_up_outlined : Icons.keyboard_arrow_down_outlined ),
          ),
          if (isPending)
            ElevatedButton.icon(onPressed: isBusy ? null : _approve, label: Text(t.approveLabel.toUpperCase()), icon: Icon(Icons.check)),
          if (isPending)
            OutlinedButton.icon(
              style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
              onPressed: isBusy ? null : _refuse,
              label: Text(t.refuseLabel.toUpperCase()),
              icon: Icon(Icons.close_outlined),
            ),
          if (!isPending)
            OutlinedButton.icon(
              style: hoverFillStyle(),
              onPressed: (isBusy || widget.isSelf || isAdminRow) ? null : _toggleActive,
              label: Text((isDisabled ? t.enableLabel : t.disableLabel).toUpperCase()),
              icon: Icon(isDisabled ? Icons.check : Icons.close_outlined),
            ),
          if (!widget.isSelf)
            OutlinedButton.icon(
              style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
              onPressed: isBusy ? null : _deleteWithConfirm,
              label: Text(t.genericDelete.toUpperCase()),
              icon: Icon(Icons.delete_outline, size: 16),
            ),
        ]),
        if (rowError != null) ...[
          const SizedBox(height: 8),
          Text(t.apiError(rowError!), style: const TextStyle(fontSize: 12, color: Colors.red)),
        ],
        if (expanded) ...[
          const SizedBox(height: 16),
          const Divider(height: 1, color: kLine),
          const SizedBox(height: 16),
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

  String _roleLabel(AppLocalizations t, String r) => switch (r) {
    'admin' => t.roleAdmin,
    'econome' => t.roleSteward,
    'cook' => t.roleCook,
    _ => r,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isAdminRole = role == 'admin';

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 420;

      final roleField = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.role.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
        const SizedBox(height: 8),
        Container(
          width: wide ? 160 : double.infinity,
          decoration: BoxDecoration(border: Border.all(color: kLine)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: role,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, size: 18),
              items: _roleOptions.map((r) => DropdownMenuItem(value: r, child: Text(_roleLabel(t, r)))).toList(),
              onChanged: isBusy ? null : onRoleChanged,
            ),
          ),
        ),
      ]);

      final permsField = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.customPermissions.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
        const SizedBox(height: 8),
        if (isAdminRole)
          Text(t.adminFullAccessNote, style: const TextStyle(fontSize: 13, color: kMuted))
        else
          _PermissionGrid(selected: permissions, enabled: !isBusy, onToggled: onPermissionToggled),
      ]);
      if (wide) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          roleField,
          const SizedBox(width: 24),
          Expanded(child: permsField),
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [roleField, const SizedBox(height: 16), permsField]);
    });
  }
}

class _PermissionGrid extends StatelessWidget {
  const _PermissionGrid({required this.selected, required this.enabled, required this.onToggled});
  final Set<String> selected;
  final bool enabled;
  final ValueChanged<String> onToggled;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < kAllAppPermissions.length; i += 2) {
      final left = kAllAppPermissions[i];
      final right = i + 1 < kAllAppPermissions.length ? kAllAppPermissions[i + 1] : null;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _chip(context, left)),
          const SizedBox(width: 10),
          if (right != null) Expanded(child: _chip(context, right)) else const Spacer(),
        ]),
      ));
    }
    return Column(children: rows);
  }

  Widget _chip(BuildContext context, String key) {
    final t = AppLocalizations.of(context)!;
    final checked = selected.contains(key);
    return InkWell(
      onTap: enabled ? () => onToggled(key) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: checked ? kInk : Colors.white, border: Border.all(color: checked ? kInk : kLine)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(permissionLabel(t, key), style: TextStyle(fontSize: 14, color: checked ? Colors.white : kInk))),
          if (checked) const Icon(Icons.check, size: 16, color: Colors.white),
        ]),
      ),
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