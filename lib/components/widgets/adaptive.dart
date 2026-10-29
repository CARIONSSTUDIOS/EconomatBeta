import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:economat/components/widgets/duo_bridge.dart';
import 'package:flutter/widgets.dart';

/// Layout helpers for screens that aren't a plain rectangle in portrait.

/// The hinge or fold that splits the screen into a left and a right half
/// (Surface Duo spanned, Galaxy Fold or iPhone Duo half-opened...), in
/// logical screen coordinates. null on ordinary screens and on a fold lying
/// flat, where the screen is continuous and there is nothing to avoid.
Rect? verticalHinge(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  for (final feature in MediaQuery.displayFeaturesOf(context)) {
    if (feature.type == DisplayFeatureType.cutout) continue; // camera notch
    final bounds = feature.bounds;
    final splits = bounds.width > 0 || feature.state == DisplayFeatureState.postureHalfOpened;
    final vertical = bounds.height >= size.height - 1 && bounds.left > 0 && bounds.right < size.width;
    if (splits && vertical) return bounds;
  }
  return null;
}

/// Phone held sideways: too little height for a top bar + bottom bar, so the
/// navigation moves to a side rail.
bool isCompactLandscape(Size size) => size.height < 500 && size.width > size.height;

/// iPhone Duo: the full-height column iOS keeps on the camera side for its
/// vertical bars (safe-area inset of that side). The camera and the clock
/// cover its top or its bottom, depending on how the phone is held:
/// [coveredTop] and [coveredBottom] are the heights to keep clear.
typedef BarColumn = ({bool onRight, double width, double coveredTop, double coveredBottom});

/// The [BarColumn] on an iPhone Duo screen that has one, null elsewhere.
BarColumn? verticalBarColumn(BuildContext context) {
  final onRight = DuoScope.of(context).barOnRight;
  if (onRight == null) return null;
  final size = MediaQuery.sizeOf(context);
  final padding = MediaQuery.paddingOf(context);
  final width = math.max(84.0, onRight ? padding.right : padding.left);
  var coveredTop = padding.top;
  var coveredBottom = padding.bottom;
  for (final area in DuoScope.of(context).occlusions) {
    final inColumn = onRight ? area.right > size.width - width : area.left < width;
    if (!inColumn) continue;
    // Held with the camera at the bottom: the clock and camera are down there.
    if (area.center.dy < size.height / 2) {
      coveredTop = math.max(coveredTop, area.bottom);
    } else {
      coveredBottom = math.max(coveredBottom, size.height - area.top);
    }
  }
  return (onRight: onRight, width: width, coveredTop: coveredTop, coveredBottom: coveredBottom);
}

/// Lays [child] out beside a [BarColumn] as if the column weren't there: the
/// size shrinks by the column, that side's inset is already used, and on the
/// left the hinge moves with the content so [verticalHinge] still matches.
Widget besideColumn(BuildContext context, BarColumn column, {required Widget child}) {
  final data = MediaQuery.of(context);
  final dx = column.onRight ? 0.0 : -column.width;
  return MediaQuery(
    data: data.removePadding(removeLeft: !column.onRight, removeRight: column.onRight).copyWith(
      size: Size(data.size.width - column.width, data.size.height),
      displayFeatures: [
        for (final f in data.displayFeatures) DisplayFeature(bounds: f.bounds.translate(dx, 0), type: f.type, state: f.state),
      ],
    ),
    child: child,
  );
}