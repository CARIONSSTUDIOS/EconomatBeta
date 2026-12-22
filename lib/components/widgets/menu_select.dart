import 'dart:math' as math;

import 'package:economat/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef MenuOption<T> = ({T value, String label});

/// The web's dropdown (kit.tsx Select): an input-like button with a chevron,
/// and a short bordered list under it, the current value filled with ink.
class MenuSelect<T> extends StatefulWidget {
  const MenuSelect({
    super.key, required this.value, required this.options, required this.onChanged,
    this.placeholder = '—', this.enabled = true,
  });
  final T? value;
  final List<MenuOption<T>> options;
  final ValueChanged<T> onChanged;
  final String placeholder;
  final bool enabled;

  @override
  State<MenuSelect<T>> createState() => _MenuSelectState<T>();
}

class _MenuSelectState<T> extends State<MenuSelect<T>> {
  final _portal = OverlayPortalController();

  void _close() {
    if (_portal.isShowing) setState(_portal.hide);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.options.where((o) => o.value == widget.value).firstOrNull;
    final open = _portal.isShowing;
    return _Anchored(
      portal: _portal,
      onDismiss: _close,
      menu: (context) => _MenuList<T>(
        options: widget.options,
        value: widget.value,
        onPick: (value) {
          _close();
          widget.onChanged(value);
        },
      ),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: !widget.enabled ? null : () => setState(_portal.toggle),
          child: InputDecorator(
            isFocused: open,
            decoration: InputDecoration(
              enabled: widget.enabled,
              suffixIcon: Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 18, color: kMuted),
              suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20),
            ),
            child: Text(
              selected?.label ?? widget.placeholder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14.4, color: selected == null ? kMuted : kInk),
            ),
          ),
        ),
      ),
    );
  }
}

/// The web's Combobox (product picker): a text field with the same list of
/// suggestions under it while typing.
class MenuCombo extends StatefulWidget {
  const MenuCombo({
    super.key, required this.controller, required this.options, this.onChanged,
    this.hint, this.emptyLabel, this.enabled = true,
  });
  final TextEditingController controller;
  final List<String> options;
  final ValueChanged<String>? onChanged;
  final String? hint;
  final String? emptyLabel;
  final bool enabled;

  @override
  State<MenuCombo> createState() => _MenuComboState();
}

class _MenuComboState extends State<MenuCombo> {
  final _portal = OverlayPortalController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!mounted) return;
      setState(() => _focus.hasFocus && widget.enabled ? _portal.show() : _portal.hide());
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _close() {
    if (_portal.isShowing) setState(_portal.hide);
  }

  List<String> get _filtered {
    final query = widget.controller.text.trim().toLowerCase();
    if (query.isEmpty) return widget.options;
    return widget.options.where((o) => o.toLowerCase().contains(query)).toList();
  }

  void _pick(String value) {
    widget.controller.text = value;
    widget.onChanged?.call(value);
    _close();
  }

  @override
  Widget build(BuildContext context) => _Anchored(
    portal: _portal,
    onDismiss: _close,
    menu: (context) => _MenuList<String>(
      options: [for (final o in _filtered) (value: o, label: o)],
      value: widget.controller.text,
      emptyLabel: widget.emptyLabel,
      onPick: _pick,
    ),
    child: TextField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      style: const TextStyle(fontSize: 14.4),
      decoration: InputDecoration(hintText: widget.hint),
      onTap: () => setState(_portal.show),
      onChanged: (value) {
        setState(_portal.show);
        widget.onChanged?.call(value);
      },
    ),
  );
}

/// Shows [menu] right under [child] (above it when there's no room below),
/// as wide as it. A tap elsewhere or Esc closes it.
class _Anchored extends StatelessWidget {
  const _Anchored({required this.portal, required this.onDismiss, required this.menu, required this.child});
  final OverlayPortalController portal;
  final VoidCallback onDismiss;
  final WidgetBuilder menu;
  final Widget child;

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: portal,
    onTapOutside: (_) => onDismiss(),
    child: CallbackShortcuts(
      bindings: {if (portal.isShowing) const SingleActivator(LogicalKeyboardKey.escape): onDismiss},
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: portal,
        overlayChildBuilder: (context, info) {
          // The button's rectangle in the overlay.
          final origin = MatrixUtils.transformPoint(info.childPaintTransform, Offset.zero);
          final size = info.childSize;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          final below = info.overlaySize.height - keyboard - origin.dy - size.height - 8;
          final wanted = _MenuList.heightFor(context);
          final above = below < math.min(wanted, 120) && origin.dy > below;
          return Positioned(
            left: origin.dx,
            width: size.width,
            top: above ? null : origin.dy + size.height + 4,
            bottom: above ? info.overlaySize.height - origin.dy + 4 : null,
            child: TapRegion(
              groupId: portal,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: math.max(44, math.min(wanted, above ? origin.dy - 8 : below))),
                child: menu(context),
              ),
            ),
          );
        },
        child: child,
      ),
    ),
  );
}

class _MenuList<T> extends StatelessWidget {
  const _MenuList({required this.options, required this.value, required this.onPick, this.emptyLabel});
  final List<MenuOption<T>> options;
  final T? value;
  final ValueChanged<T> onPick;
  final String? emptyLabel;

  /// Web `.menu-panel`: max-height 8rem, more with large text.
  static double heightFor(BuildContext context) => MediaQuery.textScalerOf(context).scale(128);

  @override
  Widget build(BuildContext context) => Material(
    color: kPaper,
    elevation: 6,
    shadowColor: palette.panelShadow,
    shape: Border.all(color: kLineStrong),
    clipBehavior: Clip.antiAlias,
    child: options.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Text(emptyLabel ?? '—', style: TextStyle(fontSize: 13, color: kMuted)),
          )
        : ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (context, i) {
              final option = options[i];
              final selected = option.value == value;
              return InkWell(
                onTap: () => onPick(option.value),
                hoverColor: selected ? Colors.transparent : kSurface,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? kInk : null,
                    border: i == options.length - 1 ? null : Border(bottom: BorderSide(color: kLine.withValues(alpha: 0.5))),
                  ),
                  child: Text(option.label, style: TextStyle(fontSize: 14.4, color: selected ? kOnInk : kInk)),
                ),
              );
            },
          ),
  );
}