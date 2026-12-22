import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Small building blocks shared by every screen, mirroring the web's
/// components/ui/kit.tsx and globals.css classes.

/// `.eyebrow`: small uppercase label.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: eyebrowStyle(color: color));
}

/// `.rule`: 1 px separator line.
class Rule extends StatelessWidget {
  const Rule({super.key});

  @override
  Widget build(BuildContext context) => Container(height: 1, color: kLine);
}

/// Section heading used on the dashboard: light title, optional eyebrow on
/// the right, then a rule (web: `display text-xl` + `Eyebrow` + `.rule mt-4`).
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: Text(title, style: displayStyle(20))),
      if (trailing != null) Eyebrow(trailing!),
    ]),
    const SizedBox(height: 16),
    const Rule(),
  ]);
}

/// `.chip`: small uppercase tag. [active] = filled ink (`.chip--active`);
/// [strong] = ink border and text (`.status-low`, e.g. pending account).
class AppChip extends StatelessWidget {
  const AppChip(this.label, {super.key, this.active = false, this.strong = false});
  final String label;
  final bool active;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final fg = active ? kOnInk : (strong ? kInk : kInkSoft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? kInk : null,
        border: Border.all(color: active || strong ? kInk : kLineStrong),
      ),
      child: Text(
        label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 1.7, color: fg),
      ),
    );
  }
}

/// `.icon-btn`: square bordered button that fills with ink on hover, or
/// while its panel is open ([active]). Optional count [badge] (`.dot`).
class SquareIconButton extends StatefulWidget {
  const SquareIconButton({
    super.key,
    this.icon,
    this.label,
    required this.onTap,
    this.active = false,
    this.badge = 0,
    this.badgeColor,
    this.size = 42,
    this.iconSize = 18,
    this.tooltip,
  }) : assert(icon != null || label != null);

  final IconData? icon;

  /// Text instead of an icon (language toggle).
  final String? label;
  final VoidCallback? onTap;
  final bool active;
  final int badge;

  /// Badge fill; default ink (web `.dot`), kPending for accounts (`.dot-amber`).
  final Color? badgeColor;
  final double size;
  final double iconSize;
  final String? tooltip;

  @override
  State<SquareIconButton> createState() => _SquareIconButtonState();
}

class _SquareIconButtonState extends State<SquareIconButton> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final filled = widget.active || hovered;
    final fg = filled ? kOnInk : kInk;
    final content = widget.icon != null
        ? Icon(widget.icon, size: widget.iconSize, color: fg)
        : Text(widget.label!, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 1.8, color: fg));

    Widget button = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: widget.size,
          constraints: BoxConstraints(minWidth: widget.size),
          padding: widget.label != null ? const EdgeInsets.symmetric(horizontal: 12) : EdgeInsets.zero,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? kInk : Colors.transparent,
            border: Border.all(color: filled ? kInk : kLine),
          ),
          child: content,
        ),
      ),
    );

    if (widget.badge > 0) {
      button = Stack(clipBehavior: Clip.none, children: [
        button,
        Positioned(
          top: -5,
          right: -5,
          child: IgnorePointer(
            child: Container(
              constraints: const BoxConstraints(minWidth: 17),
              height: 17,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.badgeColor ?? kInk,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: kBg),
              ),
              child: Text(
                widget.badge > 99 ? '99+' : '${widget.badge}',
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: kOnInk, height: 1),
              ),
            ),
          ),
        ),
      ]);
    }
    return widget.tooltip == null ? button : Tooltip(message: widget.tooltip!, child: button);
  }
}

/// `.bottomnav`: thin top border, uppercase labels, a 2 px ink tick above the
/// active item (no Material pill). Centered on large screens, evenly spread
/// on phones (web @media max-width 767px). Across a hinge, half the items go
/// on each screen so none sits on the hinge. Stays clear of the side insets.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.items, required this.selected, required this.onSelected});
  final List<({IconData icon, String label})> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 768;
    final padding = MediaQuery.paddingOf(context);
    final gap = (width * 0.05).clamp(8.0, 56.0);
    final hinge = verticalHinge(context);

    final cells = [
      for (var i = 0; i < items.length; i++)
        _NavItem(icon: items[i].icon, label: items[i].label, active: i == selected, onTap: () => onSelected(i)),
    ];

    final Widget row;
    if (hinge != null) {
      final split = (cells.length + 1) ~/ 2;
      row = Row(children: [
        SizedBox(width: hinge.left - padding.left, child: Row(children: [for (final c in cells.take(split)) Expanded(child: c)])),
        SizedBox(width: hinge.width),
        Expanded(child: Row(children: [for (final c in cells.skip(split)) Expanded(child: c)])),
      ]);
    } else if (compact) {
      row = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [for (final c in cells) Expanded(child: c)]),
      );
    } else {
      row = Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < cells.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          ConstrainedBox(constraints: const BoxConstraints(minWidth: 70), child: cells[i]),
        ],
      ]);
    }

    return Container(
      height: (compact ? 64 : 72) + padding.bottom,
      padding: EdgeInsets.only(left: padding.left, right: padding.right, bottom: padding.bottom),
      decoration: BoxDecoration(color: kPaper, border: Border(top: BorderSide(color: kLine))),
      child: row,
    );
  }
}

/// Phone held sideways: the same items in a narrow rail on the left, with
/// the tick on the rail's outer edge. On an iPhone Duo the rail fills iOS's
/// bar column instead ([column]), on its side, below the camera and clock.
class AppSideNav extends StatelessWidget {
  const AppSideNav({super.key, required this.items, required this.selected, required this.onSelected, this.column});
  final List<({IconData icon, String label})> items;
  final int selected;
  final ValueChanged<int> onSelected;
  final BarColumn? column;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final column = this.column;
    final onRight = column?.onRight ?? false;
    final edge = BorderSide(color: kLine);
    return Container(
      // No column: 84 px beside the notch-side inset.
      width: column?.width ?? 84 + padding.left,
      padding: column == null
          ? EdgeInsets.only(left: padding.left)
          : EdgeInsets.only(top: column.coveredTop, bottom: column.coveredBottom),
      decoration: BoxDecoration(color: kPaper, border: onRight ? Border(left: edge) : Border(right: edge)),
      // Centered, and scrolls instead of overflowing if the room left is too
      // small. Stretch: each item takes the rail's full width, so the tick
      // sits on the rail's edge instead of against the first letter.
      child: LayoutBuilder(builder: (context, constraints) => Center(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < items.length; i++)
          SizedBox(
            height: (constraints.maxHeight / items.length).clamp(48.0, 64.0),
            child: _NavItem(
              icon: items[i].icon,
              label: items[i].label,
              active: i == selected,
              tick: onRight ? _Tick.right : _Tick.left,
              onTap: () => onSelected(i),
            ),
          ),
      ])))),
    );
  }
}

/// Where the active item's tick goes: above it (bottom bar) or on the
/// rail's outer edge.
enum _Tick { top, left, right }

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon, required this.label, required this.active, required this.onTap,
    this.tick = _Tick.top,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  /// Side rail: the active tick is vertical, on the left or right edge.
  final _Tick tick;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.active || hovered ? kInk : kMuted;
    // Phones: tighter spacing and up to 2 lines ("Tableau de bord").
    final rail = widget.tick != _Tick.top;
    final compact = rail || MediaQuery.sizeOf(context).width < 768;
    final tick = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: rail ? 2 : (widget.active ? 26 : 0),
      height: rail ? (widget.active ? 26 : 0) : 2,
      color: kInk,
    );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Stack(alignment: Alignment.center, children: [
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(widget.icon, size: 19, color: color),
            const SizedBox(height: 5),
            // One line, shrunk if a long word doesn't fit (web: 8px on phones).
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.label.toUpperCase(),
                  maxLines: 1,
                  style: TextStyle(fontSize: compact ? 8.4 : 9, fontWeight: FontWeight.w500, letterSpacing: compact ? 0.45 : 1.8, height: 1.2, color: color),
                ),
              ),
            ),
          ]),
          switch (widget.tick) {
            _Tick.top => Positioned(top: 0, child: tick),
            _Tick.left => Positioned(left: 0, child: tick),
            _Tick.right => Positioned(right: 0, child: tick),
          },
        ]),
      ),
    );
  }
}