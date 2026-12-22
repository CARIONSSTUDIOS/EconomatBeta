import 'package:economat/api/theme_mode_controller.dart';
import 'package:flutter/material.dart';

/// The two palettes, taken from the web's globals.css (:root and
/// html[data-theme="dark"]). rgba() lines are pre-blended on the background.
class AppPalette {
  const AppPalette({
    required this.ink, required this.inkSoft, required this.onInk, required this.bg,
    required this.surface, required this.paper, required this.line, required this.lineStrong,
    required this.muted, required this.faint, required this.danger, required this.pending,
    required this.stable, required this.soon, required this.expired,
    required this.backdrop, required this.panelShadow,
  });

  final Color ink;         // text, solid buttons, selected chips (web --ink)
  final Color inkSoft;     // secondary body text, chip text (web --ink-soft)
  final Color onInk;       // text/icons drawn ON an ink (or danger/pending) fill (web --bg)
  final Color bg;          // page background (web --bg)
  final Color surface;     // grey cells: stat strips, counters (web --bg-2)
  final Color paper;       // cards, panels (web --paper)
  final Color line;        // borders, dividers (web --line)
  final Color lineStrong;  // inputs, outline buttons, chips (web --line-strong)
  final Color muted;       // labels, secondary text (web --muted)
  final Color faint;       // hints, lowest priority (web --faint)
  final Color danger;      // destructive actions, errors (web --critical)
  final Color pending;     // pending-accounts badge (web --low)
  final Color stable;      // active supplier dot, gauge (web --stable)
  final Color soon;        // gauge: expiring soon (web --soon)
  final Color expired;     // gauge: expired (web --expired)
  final Color backdrop;    // dimmed page behind a side panel (web --backdrop)
  final Color panelShadow; // side panel shadow (web --shadow-panel)

  static const light = AppPalette(
    ink: Color(0xFF0A0A0A),
    inkSoft: Color(0xFF3A3A38),
    onInk: Colors.white,
    bg: Colors.white,
    surface: Color(0xFFF6F6F5),
    paper: Colors.white,
    line: Color(0xFFE1E1E1),        // rgba(10,10,10,.12)
    lineStrong: Color(0xFF9D9D9D),  // rgba(10,10,10,.40)
    muted: Color(0xFF8A8A86),
    faint: Color(0xFFB6B6B2),
    danger: Color(0xFFB23A2C),
    pending: Color(0xFFB8821F),
    stable: Color(0xFF3B7D57),
    soon: Color(0xFF9A7B2E),
    expired: Color(0xFF6A4A3D),
    backdrop: Color(0x570A0A0A),    // rgba(10,10,10,.34)
    panelShadow: Color(0x8014120E), // rgba(20,18,14,.5)
  );

  static const dark = AppPalette(
    ink: Color(0xFFF4F4F0),
    inkSoft: Color(0xFFC9C9C4),
    onInk: Color(0xFF0A0A0A),
    bg: Color(0xFF0A0A0A),
    surface: Color(0xFF161615),
    paper: Color(0xFF131312),
    line: Color(0xFF2B2B2A),        // rgba(244,244,240,.14)
    lineStrong: Color(0xFF686866),  // rgba(244,244,240,.40)
    muted: Color(0xFF8A8A86),
    faint: Color(0xFF5F5F5B),
    danger: Color(0xFFD2715F),
    pending: Color(0xFFCF9B3F),
    stable: Color(0xFF6FAE86),
    soon: Color(0xFFC2A35F),
    expired: Color(0xFFB08A78),
    backdrop: Color(0x9E000000),    // rgba(0,0,0,.62)
    panelShadow: Color(0xCC000000), // rgba(0,0,0,.8)
  );
}

/// Palette of the theme currently shown (manual choice, or the system one).
AppPalette get palette => ThemeModeController.instance.isDark ? AppPalette.dark : AppPalette.light;

// Getters (not `const`): they follow the current theme.
Color get kInk => palette.ink;
Color get kInkSoft => palette.inkSoft;
Color get kOnInk => palette.onInk;
Color get kBg => palette.bg;
Color get kSurface => palette.surface;
Color get kPaper => palette.paper;
Color get kLine => palette.line;
Color get kLineStrong => palette.lineStrong;
Color get kMuted => palette.muted;
Color get kFaint => palette.faint;
Color get kDanger => palette.danger;
Color get kPending => palette.pending;
Color get kStable => palette.stable;
Color get kSoon => palette.soon;
Color get kExpired => palette.expired;

/// Same family as the web, bundled from assets/fonts (see pubspec.yaml).
const kFontFamily = 'Inter';

// ---------------------------------------------------------------------------
// Text styles shared by every screen (web classes in globals.css).
// ---------------------------------------------------------------------------

/// `.eyebrow`: small uppercase label above a title or a section.
TextStyle eyebrowStyle({Color? color}) =>
    TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 3.4, color: color ?? kMuted);

/// `.field-label` and the small uppercase labels of stat cells.
TextStyle labelStyle({Color? color, double size = 10}) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w600, letterSpacing: 2, color: color ?? kMuted);

/// `.display`: light titles (page, card, section titles).
TextStyle displayStyle(double size, {Color? color}) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w300, letterSpacing: size * -0.015, height: 1.05, color: color);

/// `.numeric`: light, tabular figures (KPIs, counters, quantities).
TextStyle numericStyle(double size, {Color? color}) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w300,
  letterSpacing: size * -0.02,
  height: 1,
  color: color,
  fontFeatures: const [FontFeature.tabularFigures()],
);

// ---------------------------------------------------------------------------

ThemeData buildTheme(AppPalette p, Brightness brightness) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: p.lineStrong),
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: kFontFamily,
    colorScheme: ColorScheme.fromSeed(seedColor: p.ink, brightness: brightness).copyWith(
      primary: p.ink,
      onPrimary: p.onInk,
      surface: p.paper,
      onSurface: p.ink,
      error: p.danger,
    ),
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.paper, // dropdown menus
    dividerColor: p.line,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.ink, selectionColor: p.ink.withValues(alpha: 0.2)),
  );
  return base.copyWith(
    // `.input`: transparent, strong border, ink border on focus, faint placeholder.
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: TextStyle(color: p.faint, fontSize: 14),
      border: border,
      enabledBorder: border,
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: p.line)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.ink),
      ),
    ),
    // `.btn-primary` (full size): ink fill, inverts on hover, 40% when disabled.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
        elevation: const WidgetStatePropertyAll(0),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        side: WidgetStateProperty.resolveWith((states) => BorderSide(
          color: states.contains(WidgetState.disabled) ? p.ink.withValues(alpha: 0.4) : p.ink,
        )),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: kFontFamily, fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 2),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.ink.withValues(alpha: 0.4);
          if (states.contains(WidgetState.hovered)) return Colors.transparent;
          return p.ink;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) && !states.contains(WidgetState.disabled)) return p.ink;
          return p.onInk;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
  );
}

/// `.btn-line btn-sm` (default) or `.btn-danger btn-sm` (pass kDanger):
/// outline button that fills on hover/press, 40% opacity when disabled.
/// [borderColor]/[textColor] set the resting colors (default: strong line /
/// ink); [hoverColor] is the fill on hover (default: ink).
ButtonStyle hoverFillStyle({
  Color? borderColor,
  Color? textColor,
  Color? hoverColor,
}) {
  final border = borderColor ?? kLineStrong;
  final text = textColor ?? kInk;
  final fillOnHover = hoverColor ?? kInk;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
    minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontFamily: kFontFamily, fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 1.8),
    ),
    side: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return BorderSide(color: border.withValues(alpha: 0.4));
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
        return BorderSide(color: fillOnHover);
      }
      return BorderSide(color: border);
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return Colors.transparent;
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return fillOnHover;
      return Colors.transparent;
    }),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return text.withValues(alpha: 0.4);
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return kOnInk;
      return text;
    }),
  );
}

/// `.btn-primary btn-sm`: solid ink action (Save, Create, Add, Approve).
/// Inverts on hover like the web; 40% opacity when disabled.
ButtonStyle solidButtonStyle({Color? color}) {
  final fill = color ?? kInk;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
    minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
    elevation: const WidgetStatePropertyAll(0),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: kFontFamily, fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 1.8)),
    side: WidgetStateProperty.resolveWith((states) => BorderSide(
      color: states.contains(WidgetState.disabled) ? fill.withValues(alpha: 0.4) : fill,
    )),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.hovered) && !states.contains(WidgetState.disabled)) return fill;
      return kOnInk;
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return fill.withValues(alpha: 0.4);
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return Colors.transparent;
      return fill;
    }),
  );
}

/// `.btn-ghost btn-sm`: text-only secondary action.
ButtonStyle ghostButtonStyle() => ButtonStyle(
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
  minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
  shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: kFontFamily, fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 1.6)),
  foregroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return kMuted.withValues(alpha: 0.4);
    if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return kInk;
    return kMuted;
  }),
);