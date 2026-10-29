import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:economat/components/widgets/ui_kit.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web `.panel` easing: cubic-bezier(0.22, 1, 0.36, 1).
const _ease = Cubic(0.22, 1, 0.36, 1);

/// Opens a right-hand side panel, like the web's PanelShell:
/// - width min(440, 92% of the screen), or min(780, 96%) when [wide];
/// - dimmed + blurred page behind it; tap outside or Esc closes it;
/// - slides in from 24 px with a fade.
/// [builder] returns the panel content, normally a [SidePanel].
Future<void> showSidePanel(
    BuildContext context, {
      required String label,
      bool wide = false,
      required WidgetBuilder builder,
    }) {
  return showGeneralDialog(
    context: context,
    barrierLabel: label,
    barrierColor: Colors.transparent, // the dim + blur is drawn below
    barrierDismissible: true, // enables Esc
    // Dual screen: open on the right screen (Flutter keeps dialog routes off
    // the hinge, on the screen holding this point).
    anchorPoint: const Offset(double.infinity, 0),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, _) => _SidePanelLayer(
      animation: animation,
      wide: wide,
      child: builder(context),
    ),
  );
}

class _SidePanelLayer extends StatelessWidget {
  const _SidePanelLayer({required this.animation, required this.wide, required this.child});
  final Animation<double> animation;
  final bool wide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: animation, curve: _ease);
    return LayoutBuilder(builder: (context, constraints) {
      final screen = constraints.maxWidth;
      // Never under the inset on the far side (iPhone Duo camera column).
      final room = screen - MediaQuery.paddingOf(context).left;
      final width = math.min(room, wide ? math.min(780.0, screen * 0.96) : math.min(440.0, screen * 0.92));
      return Stack(children: [
        // Backdrop (web .panel-backdrop): tap = close.
        Positioned.fill(
          child: FadeTransition(
            opacity: curved,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: ColoredBox(color: palette.backdrop),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: width,
          child: FadeTransition(
            opacity: curved,
            child: AnimatedBuilder(
              animation: curved,
              builder: (_, panel) => Transform.translate(offset: Offset(24 * (1 - curved.value), 0), child: panel),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: kPaper,
                  border: Border(left: BorderSide(color: kLine)),
                  boxShadow: [
                    BoxShadow(color: palette.panelShadow, offset: const Offset(0, 30), blurRadius: 80, spreadRadius: -40),
                  ],
                ),
                child: Material(type: MaterialType.transparency, child: child),
              ),
            ),
          ),
        ),
      ]);
    });
  }
}

/// Panel frame: header (eyebrow, title, optional meta, close) over a body.
/// [child] is the body and should scroll itself; pad it with [bodyPadding].
class SidePanel extends StatelessWidget {
  const SidePanel({super.key, this.eyebrow, required this.title, this.meta, required this.child});

  /// Web `.panel-body` padding.
  static const bodyPadding = EdgeInsets.fromLTRB(24, 22, 24, 40);

  final String? eyebrow;
  final String title;
  final String? meta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SafeArea(
      left: false,
      // The on-screen keyboard shrinks the body instead of covering fields.
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 6)],
                  Text(title, style: displayStyle(24)),
                ]),
              ),
              if (meta != null) ...[
                const SizedBox(width: 12),
                Text(meta!.toUpperCase(), style: labelStyle(size: 9.5).copyWith(letterSpacing: 1.6)),
              ],
              const SizedBox(width: 8),
              SquareIconButton(
                icon: Icons.close,
                size: 36,
                iconSize: 16,
                tooltip: t.closeLabel,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ]),
          ),
          Expanded(child: child),
        ]),
      ),
    );
  }
}