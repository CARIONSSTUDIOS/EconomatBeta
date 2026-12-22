import 'dart:ui' show PointerDeviceKind;

import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Web QuantityWheel: a column of numbers from 1 to [max] that spins and
/// settles on one. Faster than a keyboard in the middle of service. The
/// arrow keys move it too.
class QuantityWheel extends StatefulWidget {
  const QuantityWheel({super.key, required this.value, required this.max, required this.onChanged, required this.label});
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final String label;

  @override
  State<QuantityWheel> createState() => _QuantityWheelState();
}

class _QuantityWheelState extends State<QuantityWheel> {
  static const _item = 38.0;
  late final FixedExtentScrollController _scroll = FixedExtentScrollController(initialItem: _index(widget.value));

  int get _ceiling => widget.max < 1 ? 1 : widget.max;
  int _index(int value) => value.clamp(1, _ceiling) - 1;

  @override
  void didUpdateWidget(QuantityWheel old) {
    super.didUpdateWidget(old);
    if (_scroll.hasClients && _scroll.selectedItem != _index(widget.value)) {
      _scroll.animateToItem(_index(widget.value), duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final next = (widget.value + delta).clamp(1, _ceiling);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final item = MediaQuery.textScalerOf(context).scale(_item);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(-1),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _step(1),
        },
        child: Focus(
          child: Semantics(
            label: widget.label,
            value: '${widget.value}',
            increasedValue: '${(widget.value + 1).clamp(1, _ceiling)}',
            decreasedValue: '${(widget.value - 1).clamp(1, _ceiling)}',
            onIncrease: () => _step(1),
            onDecrease: () => _step(-1),
            child: SizedBox(
              width: 88,
              height: item * 5,
              child: Stack(children: [
                Positioned(
                  top: item * 2,
                  height: item,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: kLineStrong))),
                    ),
                  ),
                ),
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
                    stops: [0, 0.28, 0.72, 1],
                  ).createShader(rect),
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      scrollbars: false,
                      dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad},
                    ),
                    child: ListWheelScrollView.useDelegate(
                      controller: _scroll,
                      itemExtent: item,
                      diameterRatio: 100,
                      perspective: 0.0001,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: (index) {
                        if (index + 1 != widget.value) widget.onChanged(index + 1);
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: _ceiling,
                        builder: (context, index) => GestureDetector(
                          onTap: () => widget.onChanged(index + 1),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: numericStyle(index + 1 == widget.value ? 21.6 : 16, color: index + 1 == widget.value ? kInk : kFaint),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(widget.label.toUpperCase(), style: TextStyle(fontSize: 9.3, letterSpacing: 1.5, color: kMuted)),
          const SizedBox(height: 4),
          Text(t.quantityOutOf(_ceiling), style: TextStyle(fontSize: 11.5, color: kMuted)),
        ]),
      ),
    ]);
  }
}