import 'dart:io' show Platform;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// iPhone Duo (iOS 27.1+). Flutter reads folds and hinges on Android only, so
/// on iOS the native side (ios/Runner/AppDelegate.swift, DuoBridge) sends
/// what UIKit reports. Everything stays empty on other devices.
class DuoInfo {
  const DuoInfo({this.folds = const [], this.occlusions = const [], this.barOnRight});

  /// Where the screen should be divided: the crease while the phone is
  /// half-open (UIKit "division" regions). Empty when it lies flat.
  final List<Rect> folds;

  /// Areas covered by the camera and the clock (UIKit "occlusion" regions).
  final List<Rect> occlusions;

  /// Side where iOS puts vertical bars (UIKit verticalBarEdge): true = right,
  /// false = left, null = none (bars stay horizontal).
  final bool? barOnRight;

  /// The folds as Flutter display features, the way Android reports them,
  /// so verticalHinge() and dialogs (DisplayFeatureSubScreen) work unchanged.
  List<DisplayFeature> get displayFeatures => [
    for (final fold in folds)
      DisplayFeature(bounds: fold, type: DisplayFeatureType.fold, state: DisplayFeatureState.postureHalfOpened),
  ];

  static List<Rect> _rects(Object? list) => [
    for (final r in (list as List? ?? const []).cast<List>())
      Rect.fromLTWH((r[0] as num).toDouble(), (r[1] as num).toDouble(), (r[2] as num).toDouble(), (r[3] as num).toDouble()),
  ];

  /// Message from the native side: {folds: [[x, y, w, h]...], occlusions: [...], bar: 'left' | 'right' | null}.
  factory DuoInfo.fromMessage(Map message) => DuoInfo(
    folds: _rects(message['folds']),
    occlusions: _rects(message['occlusions']),
    barOnRight: switch (message['bar']) { 'right' => true, 'left' => false, _ => null },
  );
}

/// Latest geometry sent by the native side.
final duoInfo = ValueNotifier<DuoInfo>(const DuoInfo());

/// Starts listening (iOS only). An app built without the native part simply
/// never answers: nothing changes.
void startDuoBridge() {
  if (kIsWeb || !Platform.isIOS) return;
  const channel = MethodChannel('economat/duo');
  channel.setMethodCallHandler((call) async {
    if (call.method == 'update' && call.arguments is Map) duoInfo.value = DuoInfo.fromMessage(call.arguments as Map);
  });
  // After the first frame: the Flutter view exists, the native side can watch it.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    channel.invokeMethod<void>('start').catchError((Object _) {});
  });
}

/// Gives the whole app access to [duoInfo] (see appBuilder in main.dart).
class DuoScope extends InheritedNotifier<ValueNotifier<DuoInfo>> {
  const DuoScope({super.key, required super.notifier, required super.child});

  static DuoInfo of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DuoScope>()?.notifier?.value ?? const DuoInfo();
}