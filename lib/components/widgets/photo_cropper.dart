import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Where the picture is framed: [zoom] 1 to 4, and the pan as -1..1 of what
/// can move (0 = centred).
typedef Framing = ({double zoom, double panX, double panY});

/// Side of the square cut from an image whose shorter side is [shortSide]: it
/// shrinks as [zoom] grows, without going under 32 px or over the image.
int cropSide(int shortSide, double zoom) => (shortSide / zoom).round().clamp(math.min(32, shortSide), shortSide);

/// Web PhotoCropper: a round frame the picture is dragged in, zoomed with two
/// fingers or the wheel. The frame shows exactly what will be saved.
class PhotoFrame extends StatefulWidget {
  const PhotoFrame({super.key, required this.bytes, required this.framing, required this.onChanged});
  final Uint8List bytes;
  final Framing framing;
  final ValueChanged<Framing> onChanged;

  static const size = 260.0, maxZoom = 4.0;

  @override
  State<PhotoFrame> createState() => _PhotoFrameState();
}

class _PhotoFrameState extends State<PhotoFrame> {
  /// The picture's size in pixels, as drawn (its orientation applied).
  Size? natural;
  double _pinchStart = 1;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(PhotoFrame old) {
    super.didUpdateWidget(old);
    if (!identical(old.bytes, widget.bytes)) {
      natural = null;
      _measure();
    }
  }

  Future<void> _measure() async {
    final bytes = widget.bytes;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final size = Size(frame.image.width.toDouble(), frame.image.height.toDouble());
      frame.image.dispose();
      codec.dispose();
      if (mounted && identical(bytes, widget.bytes)) setState(() => natural = size);
    } catch (_) {
      // Not a picture: the frame stays empty, saving says why.
    }
  }

  double _side(Size image, double zoom) => cropSide(image.shortestSide.round(), zoom).toDouble();

  /// The picture's point at the middle of the frame.
  Offset _center(Size image, Framing f) {
    final side = _side(image, f.zoom);
    return Offset(image.width / 2 + f.panX * (image.width - side) / 2, image.height / 2 + f.panY * (image.height - side) / 2);
  }

  /// [center] at [zoom], kept where the frame stays covered.
  Framing _framing(Size image, Offset center, double zoom) {
    final side = _side(image, zoom);
    double pan(double at, double length) => length - side <= 0 ? 0 : ((at - length / 2) / ((length - side) / 2)).clamp(-1, 1);
    return (zoom: zoom, panX: pan(center.dx, image.width), panY: pan(center.dy, image.height));
  }

  void _move(Offset delta, double zoom, double frame) {
    final image = natural;
    if (image == null) return;
    final current = widget.framing;
    final scale = frame / _side(image, current.zoom);
    widget.onChanged(_framing(image, _center(image, current) - delta / scale, zoom.clamp(1, PhotoFrame.maxZoom)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final t = AppLocalizations.of(context)!;
    final frame = math.min(PhotoFrame.size, constraints.maxWidth);
    final image = natural;
    final framing = widget.framing;
    Widget picture = const SizedBox();
    if (image != null) {
      final scale = frame / _side(image, framing.zoom);
      final center = _center(image, framing);
      picture = Stack(children: [
        Positioned(
          left: frame / 2 - center.dx * scale,
          top: frame / 2 - center.dy * scale,
          width: image.width * scale,
          height: image.height * scale,
          child: Image.memory(widget.bytes, fit: BoxFit.fill, gaplessPlayback: true),
        ),
      ]);
    }

    return Semantics(
      label: t.cropPhoto,
      child: Listener(
        // The wheel zooms the picture instead of scrolling the panel.
        onPointerSignal: (event) {
          if (event is! PointerScrollEvent) return;
          GestureBinding.instance.pointerSignalResolver.register(event, (_) {
            _move(Offset.zero, widget.framing.zoom - event.scrollDelta.dy * 0.0016, frame);
          });
        },
        child: RawGestureDetector(
          gestures: {
            _EagerScale: GestureRecognizerFactoryWithHandlers<_EagerScale>(
              _EagerScale.new,
              (recognizer) => recognizer
                ..onStart = (_) {
                  _pinchStart = widget.framing.zoom;
                }
                ..onUpdate = (details) => _move(
                  details.focalPointDelta,
                  details.pointerCount > 1 || details.scale != 1 ? _pinchStart * details.scale : widget.framing.zoom,
                  frame,
                ),
            ),
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Container(
              width: frame,
              height: frame,
              foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kLineStrong)),
              child: ClipOval(child: ColoredBox(color: kSurface, child: picture)),
            ),
          ),
        ),
      ),
    );
  });
}

/// Takes the drag at once: the panel around would otherwise scroll instead.
class _EagerScale extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}