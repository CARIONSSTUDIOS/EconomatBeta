import 'dart:async';

import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

enum ScanSource { scanner, camera }

enum CameraState { stopped, starting, ready, unsupported, denied }

String cameraMessage(AppLocalizations t, CameraState state) => switch (state) {
  CameraState.stopped => t.cameraStopped,
  CameraState.starting => t.cameraStarting,
  CameraState.ready => t.cameraOn,
  CameraState.unsupported => t.cameraUnsupported,
  CameraState.denied => t.cameraDenied,
};

/// The camera package works on these (no Windows or Linux).
bool get cameraSupported => kIsWeb || const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}.contains(defaultTargetPlatform);

/// Reading a picture also works on these (not on the web).
bool get photoSupported => !kIsWeb && cameraSupported;

/// The web's USB / camera switch, the capture area and "read from a photo".
class CapturePanel extends StatefulWidget {
  const CapturePanel({
    super.key, required this.source, required this.scannerOn, required this.busy, required this.active,
    required this.onSource, required this.onCameraState, required this.onCode, required this.onMessage,
  });
  final ScanSource source;
  final bool scannerOn;
  final bool busy;

  /// false while another page or a panel is in front: the camera stops.
  final bool active;
  final ValueChanged<ScanSource> onSource;
  final ValueChanged<CameraState> onCameraState;
  final ValueChanged<String> onCode;
  final ValueChanged<String> onMessage;

  @override
  State<CapturePanel> createState() => _CapturePanelState();
}

class _CapturePanelState extends State<CapturePanel> {
  bool readingPhoto = false;

  Future<String?> _pickPhoto(AppLocalizations t) async {
    final phone = !kIsWeb && const {TargetPlatform.android, TargetPlatform.iOS}.contains(defaultTargetPlatform);
    if (!phone) {
      return (await FilePicker.pickFile(type: FileType.image))?.path;
    }
    final from = await showDialog<ImageSource>(
      context: context,
      builder: (context) => SimpleDialog(shape: const RoundedRectangleBorder(), children: [
        SimpleDialogOption(onPressed: () => Navigator.of(context).pop(ImageSource.camera), child: Text(t.takePhoto)),
        SimpleDialogOption(onPressed: () => Navigator.of(context).pop(ImageSource.gallery), child: Text(t.chooseImage)),
      ]),
    );
    if (from == null) return null;
    return (await ImagePicker().pickImage(source: from, maxWidth: 1600, maxHeight: 1600))?.path;
  }

  Future<void> _readPhoto() async {
    final t = AppLocalizations.of(context)!;
    if (!photoSupported) {
      widget.onMessage(t.photoUnsupported);
      return;
    }
    MobileScannerController? controller;
    try {
      final path = await _pickPhoto(t);
      if (path == null || !mounted) return;
      setState(() => readingPhoto = true);
      controller = MobileScannerController(autoStart: false, formats: const [BarcodeFormat.qrCode]);
      final capture = await controller.analyzeImage(path);
      final value = capture?.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
      if (!mounted) return;
      if (value == null) {
        widget.onMessage(t.noQrInPhoto);
      } else {
        widget.onCode(value);
      }
    } on UnsupportedError {
      // The iOS Simulator can't analyse a picture.
      if (mounted) widget.onMessage(t.photoUnsupported);
    } catch (_) {
      if (mounted) widget.onMessage(t.unreadableImage);
    } finally {
      unawaited(controller?.dispose());
      if (mounted) setState(() => readingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final camera = widget.source == ScanSource.camera;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(border: Border.all(color: kLine)),
        child: Row(children: [
          _Mode(icon: Icons.usb, label: t.usbMode, selected: !camera, onTap: () => widget.onSource(ScanSource.scanner)),
          _Mode(icon: Icons.photo_camera_outlined, label: t.cameraMode, selected: camera, onTap: () => widget.onSource(ScanSource.camera)),
        ]),
      ),
      const SizedBox(height: 20),
      if (camera)
        _Camera(active: widget.active, onState: widget.onCameraState, onCode: widget.onCode)
      else
        WebCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Column(children: [
            Icon(Icons.error_outline, size: 40, color: kMuted),
            const SizedBox(height: 16),
            Text(widget.scannerOn ? t.usbWaiting : t.scannerOff,
                textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: kMuted)),
          ]),
        ),
      const SizedBox(height: 20),
      WebCard(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Icons.add_photo_alternate_outlined, size: 13, color: kMuted),
            const SizedBox(width: 6),
            Expanded(child: Text(t.readFromPhoto.toUpperCase(), style: labelStyle(size: 9.9).copyWith(letterSpacing: 2.2))),
          ]),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: hoverFillStyle(),
            onPressed: readingPhoto || widget.busy ? null : _readPhoto,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 14),
            label: Text((readingPhoto ? t.reading : t.photoQr).toUpperCase()),
          ),
        ]),
      ),
    ]);
  }
}

class _Mode extends StatelessWidget {
  const _Mode({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: selected ? kInk : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: selected ? kOnInk : kMuted),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 1.7, color: selected ? kOnInk : kMuted)),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// The camera picture with the web's aiming square.
class _Camera extends StatefulWidget {
  const _Camera({required this.active, required this.onState, required this.onCode});
  final bool active;
  final ValueChanged<CameraState> onState;
  final ValueChanged<String> onCode;

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  MobileScannerController? controller;
  String? lastRead;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
    if (!cameraSupported) _report(CameraState.unsupported);
  }

  @override
  void didUpdateWidget(_Camera old) {
    super.didUpdateWidget(old);
    if (widget.active && controller == null) _start();
    if (!widget.active) _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _start() {
    if (!cameraSupported) return;
    final created = controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    created.addListener(_onCamera);
    lastRead = null;
    _report(CameraState.starting);
  }

  void _stop() {
    final old = controller;
    if (old == null) return;
    controller = null;
    old.removeListener(_onCamera);
    unawaited(old.dispose());
  }

  void _onCamera() {
    final value = controller?.value;
    if (value == null) return;
    final error = value.error;
    if (error != null) {
      _report(error.errorCode == MobileScannerErrorCode.permissionDenied ? CameraState.denied : CameraState.unsupported);
    } else if (value.isRunning) {
      _report(CameraState.ready);
    }
  }

  void _report(CameraState state) => WidgetsBinding.instance.addPostFrameCallback((_) => widget.onState(state));

  /// The same label stays in front of the camera: read once.
  void _onDetect(BarcodeCapture capture) {
    final value = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (value == null || value == lastRead) return;
    lastRead = value;
    widget.onCode(value);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final current = controller;
    Widget message(CameraState state) => ColoredBox(
      color: Colors.black87,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(cameraMessage(t, state), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFFF3EFE6))),
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRect(
        child: ColoredBox(
          color: Colors.black,
          child: current == null
              ? message(cameraSupported ? CameraState.stopped : CameraState.unsupported)
              : Stack(fit: StackFit.expand, children: [
                  MobileScanner(
                    key: ValueKey(current),
                    controller: current,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) => message(
                      error.errorCode == MobileScannerErrorCode.permissionDenied ? CameraState.denied : CameraState.unsupported,
                    ),
                    placeholderBuilder: (context) => message(CameraState.starting),
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(border: Border.all(color: Colors.white70)),
                      ),
                    ),
                  ),
                ]),
        ),
      ),
    );
  }
}