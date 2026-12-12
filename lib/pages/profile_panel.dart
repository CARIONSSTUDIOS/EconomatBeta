import 'dart:convert';
import 'dart:math' as math;

import 'package:economat/api/account_labels.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/permission_labels.dart';
import 'package:economat/api/photo_cache.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/components/widgets/side_panel.dart';
import 'package:economat/components/widgets/stat_strip.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/components/widgets/user_avatar.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

Future<void> showProfilePanel(BuildContext context, {required VoidCallback onLogout}) =>
    showSidePanel(context, label: 'Profile', builder: (_) => _ProfilePanel(onLogout: onLogout));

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
      final etag = await ApiService.uploadPhoto(dataUrl);
      final userId = sessionController.value?.user.id;
      if (userId != null) PhotoCache.put(userId, etag, UriData.parse(dataUrl).contentAsBytes());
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
      await ApiService.deletePhoto();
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
    final t = AppLocalizations.of(context)!;
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: sessionController,
      builder: (context, session, _) {
        final user = session?.user;
        if (user == null) return const SizedBox.shrink();
        return SidePanel(
          eyebrow: t.profileEyebrow,
          title: user.name,
          child: SingleChildScrollView(padding: SidePanel.bodyPadding, child: _buildContent(context, user)),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, CurrentUser user) {
    final t = AppLocalizations.of(context)!;
    final passwordReady = currentPasswordCtrl.text.isNotEmpty && newPasswordCtrl.text.isNotEmpty;
    final hasPhoto = user.photoEtag.isNotEmpty;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        UserAvatar(userId: user.id, photoEtag: user.photoEtag, initials: initialsOf(user.name), size: 64),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.2)),
            const SizedBox(height: 4),
            Text('${roleLabel(t, user.role)} · ${statusLabel(t, user.status)}'.toUpperCase(),
                style: TextStyle(fontSize: 11.5, letterSpacing: 1.8, color: kMuted)),
          ]),
        ),
      ]),
      const SizedBox(height: 20),
      // Web: two equal buttons (grid-cols-2), so they never overflow.
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: isSavingPhoto ? null : _pickPhoto,
            icon: const Icon(Icons.image_outlined, size: 14),
            label: Text(t.changePhoto.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: (!hasPhoto || isDeletingPhoto) ? null : _deletePhoto,
            icon: isDeletingPhoto
                ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: kInk))
                : const Icon(Icons.delete_outline, size: 14),
            label: Text(t.deletePhoto.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ]),
      if (photoError != null) ...[
        const SizedBox(height: 8),
        Text(t.apiError(photoError!), style: TextStyle(fontSize: 12, color: kDanger)),
      ],
      if (editingPhoto) ...[
        const SizedBox(height: 12),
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
      const SizedBox(height: 20),
      StatStrip(columns: 3, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), cells: [
        _LabelValue(label: t.role, value: roleLabel(t, user.role)),
        _LabelValue(label: t.status, value: statusLabel(t, user.status)),
        _LabelValue(label: t.rights, value: user.effectivePermissions.length.toString()),
      ]),
      const SizedBox(height: 20),
      // Web: password form in a card, fields side by side from 640 px.
      _Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Eyebrow(t.passwordSection),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, constraints) {
            final current = _PasswordInput(label: t.currentPassword, controller: currentPasswordCtrl, hints: const [AutofillHints.password]);
            final next = _PasswordInput(label: t.newPassword, controller: newPasswordCtrl, hints: const [AutofillHints.newPassword]);
            if (constraints.maxWidth < 360) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [current, const SizedBox(height: 12), next]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: current),
              const SizedBox(width: 12),
              Expanded(child: next),
            ]);
          }),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: passwordError != null
                  ? Text(t.apiError(passwordError!), style: TextStyle(fontSize: 12, color: kDanger))
                  : Text(passwordJustChanged ? t.passwordChanged : '', style: TextStyle(fontSize: 12, color: kMuted)),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              style: solidButtonStyle(),
              onPressed: (passwordReady && !isChangingPassword) ? _changePassword : null,
              icon: isChangingPassword
                  ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: kOnInk))
                  : const Icon(Icons.vpn_key_outlined, size: 14),
              label: Text(t.modify.toUpperCase()),
            ),
          ]),
        ]),
      ),
      if (!user.isAdmin && user.effectivePermissions.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Eyebrow(t.activeRights),
            const SizedBox(height: 12),
            _PermissionsGrid(permissions: user.effectivePermissions),
          ]),
        ),
      ],
      const SizedBox(height: 20),
      OutlinedButton(
        style: hoverFillStyle(borderColor: kDanger, textColor: kDanger, hoverColor: kDanger)
            .copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(44))),
        onPressed: widget.onLogout,
        child: Text(t.logout.toUpperCase()),
      ),
    ]);
  }

}

/// Web `.card p-4`.
class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
    child: child,
  );
}

class _PasswordInput extends StatelessWidget {
  const _PasswordInput({required this.label, required this.controller, required this.hints});
  final String label;
  final TextEditingController controller;
  final List<String> hints;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FieldLabel(label),
    TextField(controller: controller, obscureText: true, autofillHints: hints),
  ]);
}

class _LabelValue extends StatelessWidget {
  const _LabelValue({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: labelStyle(size: 9.3).copyWith(fontWeight: FontWeight.w400)),
    const SizedBox(height: 4),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.8)),
  ]);
}

/// Web: bordered items with a check, 2 columns from 640 px.
class _PermissionsGrid extends StatelessWidget {
  const _PermissionsGrid({required this.permissions});
  final List<String> permissions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 340 ? 2 : 1;
      final itemWidth = (constraints.maxWidth - (columns - 1) * 6) / columns;
      return Wrap(spacing: 6, runSpacing: 6, children: [
        for (final p in permissions)
          Container(
            width: itemWidth,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(border: Border.all(color: kLine)),
            child: Row(children: [
              Icon(Icons.check, size: 13, color: kInkSoft),
              const SizedBox(width: 8),
              Expanded(
                child: Text(permissionLabel(t, p), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: kInkSoft)),
              ),
            ]),
          ),
      ]);
    });
  }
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
        Eyebrow(t.cropPhoto),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRect(
            child: Container(
              width: 96,
              height: 96,
              color: kSurface,
              // EXACT preview of _cropToDataUrl: `cover` + alignment (panX, panY)
              // shows the zoom-1 crop, and scaling around that same alignment
              // point shrinks the window to base/zoom centered like the real crop.
              child: ClipRect(
                child: Transform.scale(
                  scale: zoom,
                  alignment: Alignment(panX, panY),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    alignment: Alignment(panX, panY),
                    width: 96,
                    height: 96,
                    gaplessPlayback: true,
                  ),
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
          // Web: Cancel = ghost button, Validate = primary button.
          TextButton(
            style: ghostButtonStyle(),
            onPressed: onCancel,
            child: Text(t.cancel.toUpperCase()),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: solidButtonStyle(),
            onPressed: onValidate,
            child: isSaving
                ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: kOnInk))
                : Text(t.validate.toUpperCase()),
          ),
        ]),
      ]),
    );
  }

  Widget _sliderRow(BuildContext context, String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Row(children: [
      SizedBox(width: 70, child: Text(label.toUpperCase(), style: TextStyle(fontSize: 9, color: kMuted))),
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

/// Side of the square cut from an image whose shorter side is [shortSide]: it
/// shrinks as [zoom] grows, without going under 32 px or over the image.
int cropSide(int shortSide, double zoom) => (shortSide / zoom).round().clamp(math.min(32, shortSide), shortSide);

/// Must remain a top-level function (contract of compute()).
String? _cropToDataUrl(_CropJob job) {
  final decoded = img.decodeImage(job.bytes);
  if (decoded == null) return null;

  final w = decoded.width;
  final h = decoded.height;
  final cropSize = cropSide(w < h ? w : h, job.zoom);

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