import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web `.app-shell` side padding: clamp(1rem, 4vw, 4rem).
double pageSidePadding(double width) => (width * 0.04).clamp(16.0, 64.0);

/// The web's content column stops at 1760 px.
const kPageMaxWidth = 1760.0;

/// The scrolling frame of a page: the web's margins, centered. [onRefresh]
/// adds pull-to-refresh. [controller] lets a page watch the scroll position
/// (history loads more near the end).
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.onRefresh, this.controller});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final side = pageSidePadding(constraints.maxWidth);
    final list = SingleChildScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(side, 28, side, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kPageMaxWidth - 128),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, color: kInk, child: list);
  });
}

/// Web `.view-head`: eyebrow + large light title (and an optional line under
/// it), with [trailing] on the right, under the title when there's no room.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.eyebrow, required this.title, this.subtitle, this.trailing});
  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Web .view-title: clamp(2.1rem, 4vw, 3.2rem), 2rem on phones.
    final size = width < 768 ? 32.0 : (width * 0.04).clamp(33.6, 51.2);
    final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Eyebrow(eyebrow),
      const SizedBox(height: 12),
      Text(title, style: displayStyle(size).copyWith(letterSpacing: size * -0.025, height: 1)),
      if (subtitle != null) ...[
        const SizedBox(height: 14),
        Text(subtitle!, style: TextStyle(fontSize: 14, height: 1.5, color: kMuted)),
      ],
    ]);
    final side = trailing;
    if (side == null) return heading;
    // Dual screen: the right-hand part stays clear of the hinge.
    final hinge = verticalHinge(context);
    if (hinge != null) {
      return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: heading),
        SizedBox(width: hinge.width + 48),
        Expanded(child: Align(alignment: Alignment.bottomRight, child: side)),
      ]);
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 24,
      runSpacing: 16,
      children: [heading, side],
    );
  }
}

/// Two columns side by side from [breakpoint] of the available width, stacked
/// below it. Across a hinge, one column per screen. [ratio] is the left
/// column's share when there's no hinge.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key, required this.left, required this.right,
    this.breakpoint = 1024, this.ratio = 0.5, this.gap = 32,
  });
  final Widget left;
  final Widget right;
  final double breakpoint;
  final double ratio;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final hinge = verticalHinge(context);
    final screen = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      if (hinge != null) {
        // The page is centered: what's left of it before the hinge.
        final leftWidth = hinge.left - (screen - width) / 2;
        if (leftWidth > 200 && width - leftWidth - hinge.width > 200) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: leftWidth - 16, child: left),
            SizedBox(width: hinge.width + 32),
            Expanded(child: right),
          ]);
        }
      }
      if (width < breakpoint) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, SizedBox(height: gap), right]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: (width - gap) * ratio, child: left),
        SizedBox(width: gap),
        Expanded(child: right),
      ]);
    });
  }
}

/// Web `.card` (and `.card-quiet` when [quiet]).
class WebCard extends StatelessWidget {
  const WebCard({super.key, required this.child, this.padding = const EdgeInsets.all(24), this.quiet = false});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool quiet;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: quiet ? kSurface : kPaper, border: Border.all(color: kLine)),
    child: child,
  );
}

/// Web EmptyState: short rule, title, hint and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.hint, this.action});
  final String title;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) => WebCard(
    quiet: true,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
    child: Column(children: [
      Container(width: 96, height: 1, color: kInk.withValues(alpha: 0.5)),
      const SizedBox(height: 12),
      Text(title, textAlign: TextAlign.center, style: displayStyle(20)),
      if (hint != null) ...[
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Text(hint!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: kMuted)),
        ),
      ],
      if (action != null) ...[const SizedBox(height: 12), action!],
    ]),
  );
}