import 'dart:convert';
import 'dart:ui';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/permission_labels.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

Future<void> showProfilePanel(BuildContext context, {required VoidCallback onLogout}) {
  return showGeneralDialog(
    context: context,
    barrierLabel: 'Profile',
    barrierColor: Colors.black.withAlpha(90),
    barrierDismissible: false,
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
          _ProfilePanel(onLogout: onLogout),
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
    }
  );
}

class _ProfilePanel extends StatefulWidget {
  const _ProfilePanel({required this.onLogout});
  final VoidCallback onLogout;
  @override
  State<_ProfilePanel> createState() => _ProfilePanelState();
}

class _ProfilePanelState extends State<_ProfilePanel> {
  // --- Photo / cropping ---
  Uint8List? pickedBytes;
  double zoom = 1.0;
  double panX = 0.0;
  double panY = 0.0;
  bool isSavingPhoto = false;
  bool isDeletingPhoto = false;
  Object? photoError;

  // --- Password ---
  final currentPasswordCtrl = TextEditingController();
  final newPasswordCtrl = TextEditingController();
  bool isChangingPassword = false;
  bool passwordJustChanged = false;
  Object? passwordError;

  bool get editingPhoto => pickedBytes != null;

  @override
  void initState() {
    super.initState();
    currentPasswordCtrl.addListener(_refresh);
    newPasswordCtrl.addListener(_refresh);
  }

  @override
  void dispose() {
    currentPasswordCtrl.dispose();
    newPasswordCtrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      pickedBytes = bytes;
      zoom = 1.0;
      panX = 0.0;
      panY = 0.0;
      photoError = null;
    });
  }

  void _cancelCrop() => setState(() => pickedBytes = null);

  Future<void> _validateCrop() async {
    final bytes = pickedBytes;
    if (bytes == null) return;
    setState(() {
      isSavingPhoto = true;
      photoError = null;
    });
    try {
      final dataUrl = await compute(_cropToDataUrl, _CropJob(bytes, zoom, panX, panY));
      if (dataUrl == null) throw const ApiException(ApiError.unknown);
      await ApiService.updateSelfPhoto(dataUrl);
      if (!mounted) return;
      setState(() {
        pickedBytes = null;
        isSavingPhoto = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        photoError = e;
        isSavingPhoto = false;
      });
    }
  }

  Future<void> _deletePhoto() async {
    setState(() {
      isDeletingPhoto = true;
      photoError = null;
    });
    try {
      await ApiService.updateSelfPhoto('');
      if (!mounted) return;
      setState(() => isDeletingPhoto = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        photoError = e;
        isDeletingPhoto = false;
      });
    }
  }

  Future<void> _changePassword() async {
    setState(() {
      isChangingPassword = true;
      passwordError = null;
      passwordJustChanged = false;
    });
    try {
      await ApiService.changeOwnPassword(
        current: currentPasswordCtrl.text,
        newPassword: newPasswordCtrl.text,
      );
      if (!mounted) return;
      currentPasswordCtrl.clear();
      newPasswordCtrl.clear();
      setState(() {
        isChangingPassword = false;
        passwordJustChanged = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        passwordError = e;
        isChangingPassword = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: sessionController,
      builder: (context, session, _) {
        final user = session?.user;
        if (user == null) return const SizedBox.shrink();

        return LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          return Stack(children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            Align(
              alignment: wide ? Alignment.centerRight : Alignment.center,
              child: Material(
                color: Colors.white,
                child: SizedBox(
                  width: wide ? 480 : constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: SafeArea(child: _buildContent(context, user)),
                ),
              ),
            ),
          ]);
        });
      },
    );
  }

  Widget _buildContent(BuildContext context, CurrentUser user) {
    final t = AppLocalizations.of(context)!;
    final passwordReady = currentPasswordCtrl.text.isNotEmpty && newPasswordCtrl.text.isNotEmpty;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.profileEyebrow.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 2, color: kMuted)),
              const SizedBox(height: 4),
              Text(user.name, style: const TextStyle(fontSize: 22)),
            ]),
          ),
          _CloseButton(onTap: () => Navigator.of(context).pop()),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UserAvatar(photoUrl: user.photoUrl, initials: initialsOf(user.name), size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.email, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text('${_roleLabel(t, user.role)} · ${_statusLabel(t, user.status)}'.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1, color: kMuted)),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: _pickPhoto,
                icon: const Icon(Icons.image_outlined, size: 16),
                label: Text(t.changePhoto.toUpperCase()),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: (user.photoUrl == null || user.photoUrl!.isEmpty || isDeletingPhoto)
                  ? null
                  : _deletePhoto,
                icon: isDeletingPhoto
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.delete_outline, size: 16),
                label: Text(t.deletePhoto.toUpperCase()),
              ),
            ]),
            if (photoError != null) ...[
              const SizedBox(height: 8),
              Text(t.apiError(photoError!), style: const TextStyle(fontSize: 12, color: Colors.red)),
            ],
            if (editingPhoto) ...[
              const SizedBox(height: 20),
              _CropSection(
                bytes: pickedBytes!,
                zoom: zoom,
                panX: panX,
                panY: panY,
                isSaving: isSavingPhoto,
                onZoom: (v) => setState(() => zoom = v),
                onPanX: (v) => setState(() => panX = v),
                onPanY: (v) => setState(() => panY = v),
                onCancel: isSavingPhoto ? null : _cancelCrop,
                onValidate: isSavingPhoto ? null : _validateCrop,
              ),
            ],
            const SizedBox(height: 24),
            user.isAdmin
              ? StatStrip(columns: 3, cells: [
                  _LabelValue(label: t.role, value: _roleLabel(t, user.role)),
                  _LabelValue(label: t.status, value: _statusLabel(t, user.status)),
                  _LabelValue(label: t.rights, value: user.effectivePermissions.length.toString()),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StatStrip(columns: 2, cells: [
                    _LabelValue(label: t.role, value: _roleLabel(t, user.role)),
                    _LabelValue(label: t.status, value: _statusLabel(t, user.status)),
                  ]),
                  const SizedBox(height: 20),
                  Text(t.activeRights.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: kMuted)),
                  const SizedBox(height: 12),
                  _PermissionsGrid(permissions: user.effectivePermissions),
                ]),
            const SizedBox(height: 28),
            Text(t.passwordSection.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: kMuted)),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.currentPassword.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
                  const SizedBox(height: 6),
                  TextField(controller: currentPasswordCtrl, obscureText: true),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.newPassword.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
                  const SizedBox(height: 6),
                  TextField(controller: newPasswordCtrl, obscureText: true),
                ]),
              ),
            ]),
            if (passwordError != null) ...[
              const SizedBox(height: 8),
              Text(t.apiError(passwordError!), style: const TextStyle(fontSize: 12, color: Colors.red)),
            ],
            if (passwordJustChanged) ...[
              const SizedBox(height: 8),
              Text(t.passwordChanged, style: const TextStyle(fontSize: 12, color: kMuted)),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                style: hoverFillStyle(),
                onPressed: (passwordReady && !isChangingPassword) ? _changePassword : null,
                icon: isChangingPassword
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.vpn_key_outlined, size: 16),
                label: Text(t.modify.toUpperCase()),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger),
                onPressed: widget.onLogout,
                child: Text(t.logout.toUpperCase()),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  static String _roleLabel(AppLocalizations t, String role) => switch (role) {
    'admin' => t.roleAdmin,
    'econome' => t.roleSteward,
    'cook' => t.roleCook,
    _ => role,
  };

  static String _statusLabel(AppLocalizations t, String status) => switch (status) {
    'active' => t.statusActive,
    'pending' => t.statusPending,
    'rejected' => t.statusRejected,
    'disabled' => t.statusDisabled,
    _ => status,
  };
}

class _LabelValue extends StatelessWidget {
  const _LabelValue({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: kMuted)),
    const  SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 16)),
  ]);
}

class _PermissionsGrid extends StatelessWidget {
  const _PermissionsGrid({required this.permissions});
  final List<String> permissions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final rows = <Widget>[];
    for (var i = 0; i < permissions.length; i += 2) {
      final left = permissions[i];
      final right = i + 1 < permissions.length ? permissions[i + 1] : null;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Expanded(child: _permissionItem(permissionLabel(t, left))),
          if (right != null) Expanded(child: _permissionItem(permissionLabel(t, right))),
        ]),
      ));
    }
    return Column(children: rows);
  }

  Widget _permissionItem(String label) => Row(children: [
    const Icon(Icons.check, size: 16, color: kInk),
    const SizedBox(width: 8),
    Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
  ]);
}

class _CropSection extends StatelessWidget {
  const _CropSection({
    required this.bytes, required this.zoom, required this.panX, required this.panY, required this.isSaving,
    required this.onZoom, required this.onPanX, required this.onPanY, required this.onCancel, required this.onValidate,
  });

  final Uint8List bytes;
  final double zoom;
  final double panX;
  final double panY;
  final bool isSaving;
  final ValueChanged<double> onZoom;
  final ValueChanged<double> onPanX;
  final ValueChanged<double> onPanY;
  final VoidCallback? onCancel;
  final VoidCallback? onValidate;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: kLine)),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.cropPhoto.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: kMuted)),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRect(
            child: Container(
              width: 96,
              height: 96,
              color: const Color(0xFFF4F4F2),
              // APPROXIMATE preview: the exact crop (and the only one that matters)
              // is recalculated in pixels upon confirmation (see _cropToDataUrl). The
              // sliders here only affect a low-cost visual transform.
              child: ClipRect(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..scaleByDouble(zoom, zoom, 1, 1)
                    ..translateByDouble(panX * 24, panY * 24, 0, 1),
                  child: Image.memory(bytes, fit: BoxFit.cover, width: 96, height: 96),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(children: [
              _sliderRow(context, t.zoomLabel, zoom, 1.0, 3.0, onZoom),
              _sliderRow(context, t.horizontalLabel, panX, -1.0, 1.0, onPanX),
              _sliderRow(context, t.verticalLabel, panY, -1.0, 1.0, onPanY),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(
            style: hoverFillStyle().copyWith(side: WidgetStatePropertyAll(BorderSide.none)),
            onPressed: onCancel,
            child: Text(t.cancel.toUpperCase()),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: hoverFillStyle(),
            onPressed: onValidate,
            child: isSaving
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(t.validate.toUpperCase()),
          ),
        ]),
      ]),
    );
  }

  Widget _sliderRow(BuildContext context, String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Row(children: [
      SizedBox(width: 70, child: Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, color: kMuted))),
      Expanded(
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: kInk,
            thumbColor: kInk,
            inactiveTrackColor: kLine,
          ),
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
      ),
    ]);
  }
}

/// --- Calculating the actual crop ---
///
class _CropJob {
  const _CropJob(this.bytes, this.zoom, this.panX, this.panY);
  final Uint8List bytes;
  final double zoom;
  final double panX;
  final double panY;
}

/// Must remain a top-level function (contract of compute()).
String? _cropToDataUrl(_CropJob job) {
  final decoded = img.decodeImage(job.bytes);
  if (decoded == null) return null;

  final w = decoded.width;
  final h = decoded.height;
  final baseSize = w < h ? w : h;
  final cropSize = (baseSize / job.zoom).clamp(32, baseSize.toDouble()).round();

  final maxOffsetX = (w - cropSize) / 2;
  final maxOffsetY = (h - cropSize) / 2;
  final centerX = w / 2 + job.panX * maxOffsetX;
  final centerY = h / 2 + job.panY * maxOffsetY;

  final left = (centerX - cropSize / 2).round().clamp(0, w - cropSize);
  final top = (centerY - cropSize / 2).round().clamp(0, h - cropSize);

  final cropped = img.copyCrop(decoded, x: left, y: top, width: cropSize, height: cropSize);
  final resized = img.copyResize(cropped, width: 256, height: 256);
  final jpg = img.encodeJpg(resized, quality: 82);
  return 'data:image/jpeg;base64,${base64Encode(jpg)}';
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
