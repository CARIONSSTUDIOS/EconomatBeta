import 'dart:async';

import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/app_nav.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/api/restaurant.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/components/widgets/tab_page.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/pages/scan/capture.dart';
import 'package:economat/pages/scan/location_view.dart';
import 'package:economat/pages/scan/lot_search.dart';
import 'package:economat/pages/scan/result_card.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Web ScanView: a USB scanner (or keyboard), the camera, a photo or a search
/// on the left; the lot read, with its exit, and what to scan next on the
/// right. A storage location's label opens what it holds.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with TabPage<ScanPage> {
  @override
  AppTab get tab => AppTab.scan;

  ScanSource source = ScanSource.scanner;
  bool scannerOn = true;
  CameraState camera = CameraState.stopped;

  /// The last value read, to read the lot again after a change.
  String? lastValue;
  ScanResult? result;
  List<Article> suggestions = const [];
  List<CategoryRules> categories = const [];
  String? message;
  bool reading = false;
  int _read = 0;

  /// Keys of a USB scanner: fast typing ending in Enter.
  final _buffer = StringBuffer();
  Timer? _bufferTimer;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
    activeTab.addListener(_onVisibility);
    reload();
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    activeTab.removeListener(_onVisibility);
    _bufferTimer?.cancel();
    super.dispose();
  }

  void _onVisibility() => setState(() {});

  @override
  Future<void> reload() async {
    try {
      final loaded = await Future.wait<Object>([
        ApiService.getCategories(),
        // "Scan next" before anything is read: an unreadable value answers
        // with the server's suggestions.
        if (result == null) ApiService.scan(''),
      ]);
      if (!mounted) return;
      setState(() {
        categories = loaded[0] as List<CategoryRules>;
        if (loaded.length > 1 && loaded[1] is ScannedUnknown) {
          suggestions = (loaded[1] as ScannedUnknown).suggestions;
        }
      });
      // The lot on screen may have changed elsewhere.
      final value = lastValue;
      if (value != null && result is ScannedLot) await _scan(value, quiet: true);
    } catch (_) {
      // The next read says what's wrong.
    }
  }

  @override
  void onNavRequest(NavRequest request) {
    final code = request.lotCode;
    if (code != null) _scan(code);
  }

  /// Keys count only when this page is in front (no panel or dialog over it)
  /// and no text field has the focus.
  KeyEventResult _onKey(KeyEvent event) {
    if (!mounted || !isOnScreen || source != ScanSource.scanner || !scannerOn) return KeyEventResult.ignored;
    if (ModalRoute.of(context)?.isCurrent != true) return KeyEventResult.ignored;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null && (focused.widget is EditableText || focused.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) return KeyEventResult.ignored;
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (_buffer.isEmpty) return KeyEventResult.ignored;
      final value = _buffer.toString();
      _buffer.clear();
      _bufferTimer?.cancel();
      _scan(value);
      // Not passed on: it would press whatever button has the focus.
      return KeyEventResult.handled;
    }
    final character = event.character;
    if (character == null || character.length != 1 || character.codeUnitAt(0) < 32) return KeyEventResult.ignored;
    _buffer.write(character);
    _bufferTimer?.cancel();
    // A person typing is slower than a scanner: forget it.
    _bufferTimer = Timer(const Duration(milliseconds: 120), _buffer.clear);
    return KeyEventResult.handled;
  }

  Future<void> _scan(String raw, {bool quiet = false}) async {
    final value = raw.trim();
    if (value.isEmpty || !mounted) return;
    final read = ++_read;
    final t = AppLocalizations.of(context)!;
    if (!quiet) {
      setState(() {
        reading = true;
        message = t.readingCode;
      });
    }
    try {
      final scanned = await ApiService.scan(value);
      if (!mounted || read != _read) return;
      setState(() {
        lastValue = value;
        result = scanned;
        if (scanned is ScannedLot) suggestions = scanned.suggestions;
        if (scanned is ScannedUnknown) suggestions = scanned.suggestions;
        message = scanned is ScannedUnknown ? t.qrNotInBase : null;
        reading = false;
      });
    } catch (e) {
      if (!mounted || read != _read || sessionController.value == null) return;
      setState(() {
        reading = false;
        message = e is ApiException && e.error == ApiError.notFound ? t.qrNotInBase : t.apiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final current = result;

    if (current is ScannedLocation) {
      return PageBody(children: [
        LocationView(result: current, onClose: () => setState(() => result = null)),
      ]);
    }

    final status = source == ScanSource.camera
        ? cameraMessage(t, camera)
        : (scannerOn ? t.scanReady : t.scannerOff);
    final ready = source == ScanSource.scanner ? scannerOn : camera == CameraState.ready;

    return PageBody(onRefresh: reload, children: [
      PageHeader(
        eyebrow: t.scanEyebrow,
        title: t.scanTitle,
        trailing: TextButton.icon(
          style: ghostButtonStyle(),
          // The web's way to switch the USB scanner off and on.
          onPressed: source == ScanSource.scanner ? () => setState(() => scannerOn = !scannerOn) : null,
          icon: Icon(ready ? Icons.wifi : Icons.wifi_off, size: 15, color: kMuted),
          label: Text(status.toUpperCase(), style: TextStyle(color: kMuted)),
        ),
      ),
      const SizedBox(height: 32),
      TwoColumns(
        gap: 40,
        left: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LotSearch(onOpen: (lot) => _scan(lot.qr.isEmpty ? lot.code : lot.qr)),
          const SizedBox(height: 20),
          CapturePanel(
            source: source,
            scannerOn: scannerOn,
            busy: reading,
            // The camera stops while another page or a panel is in front.
            active: isOnScreen && (ModalRoute.of(context)?.isCurrent ?? true),
            onSource: (value) => setState(() {
              source = value;
              camera = CameraState.stopped;
            }),
            onCameraState: (value) {
              if (mounted && value != camera) setState(() => camera = value);
            },
            onCode: _scan,
            onMessage: (text) => setState(() => message = text),
          ),
          if (message != null) ...[
            const SizedBox(height: 20),
            Semantics(liveRegion: true, child: Text(message!, style: TextStyle(fontSize: 13.4, color: kMuted))),
          ],
        ]),
        right: ScanResultColumn(
          result: current,
          value: lastValue,
          categories: categories,
          suggestions: suggestions,
          restaurant: restaurantNotifier.value?.name ?? '',
          onReread: () => lastValue == null ? Future<void>.value() : _scan(lastValue!, quiet: true),
          onReadLot: _scan,
        ),
      ),
    ]);
  }
}