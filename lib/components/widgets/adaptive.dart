import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

/// Layout helpers for screens that aren't a plain rectangle in portrait.

/// The hinge or fold that splits the screen into a left and a right half
/// (Surface Duo spanned, Galaxy Fold half-opened...), in logical screen
/// coordinates. null on ordinary screens and on a fold lying flat, where the
/// screen is continuous and there is nothing to avoid.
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