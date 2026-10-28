import 'package:economat/api/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The two palettes, taken from the web's globals.css (:root and
/// html[data-theme="dark"]).
class AppPalette {
  const AppPalette({
    required this.ink, required this.onInk, required this.bg, required this.surface,
    required this.paper, required this.line, required this.muted, required this.faint,
    required this.danger, required this.pending, required this.stable,
    required this.disabledFill, required this.onDisabled,
  });

  final Color ink;          // text, solid buttons, selected chips (web --ink)
  final Color onInk;        // text/icons drawn ON an ink (or danger/pending) fill
  final Color bg;           // page background (web --bg)
  final Color surface;      // grey cells: stat strips, counters (web --bg-2)
  final Color paper;        // cards, panels, inputs (web --paper)
  final Color line;         // borders, dividers (web --line)
  final Color muted;        // secondary text (web --muted)
  final Color faint;        // lowest priority (web --faint)
  final Color danger;       // destructive actions, errors (web --critical)
  final Color pending;      // pending-accounts badge (web --low)
  final Color stable;       // active supplier dot (web --stable)
  final Color disabledFill; // disabled solid button
  final Color onDisabled;   // text on a disabled solid button

  static const light = AppPalette(
    ink: Color(0xFF111111),
    onInk: Colors.white,
    bg: Color(0xFFFCFBF9),
    surface: Color(0xFFF4F4F2),
    paper: Colors.white,
    line: Color(0xFFDCDCD8),
    muted: Color(0xFF8A8A86),
    faint: Color(0xFFB6B6B2),
    danger: Color(0xFFA44333),
    pending: Color(0xFFD99A3B),
    stable: Color(0xFF3B7D57),
    disabledFill: Color(0xFFA3A3A0),
    onDisabled: Colors.white,
  );

  static const dark = AppPalette(
    ink: Color(0xFFF4F4F0),
    onInk: Color(0xFF0A0A0A),
    bg: Color(0xFF0A0A0A),
    surface: Color(0xFF161615),
    paper: Color(0xFF131312),
    line: Color(0xFF2B2B2A),
    muted: Color(0xFF8A8A86),
    faint: Color(0xFF5F5F5B),
    danger: Color(0xFFD2715F),
    pending: Color(0xFFCF9B3F),
    stable: Color(0xFF6FAE86),
    disabledFill: Color(0xFF3A3A38),
    onDisabled: Color(0xFF8A8A86),
  );
}

/// Palette of the theme currently shown (manual choice, or the system one).
AppPalette get palette => ThemeModeController.instance.isDark ? AppPalette.dark : AppPalette.light;

// Same names as before, so the widgets don't change. They are getters now
// (not `const`): they can't be used inside a `const` expression anymore.
Color get kInk => palette.ink;
Color get kOnInk => palette.onInk;
Color get kBg => palette.bg;
Color get kSurface => palette.surface;
Color get kPaper => palette.paper;
Color get kLine => palette.line;
Color get kMuted => palette.muted;
Color get kFaint => palette.faint;
Color get kDanger => palette.danger;
Color get kPending => palette.pending;
Color get kStable => palette.stable;

ThemeData buildTheme(AppPalette p, Brightness brightness) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: p.line),
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(seedColor: p.ink, brightness: brightness).copyWith(
      primary: p.ink,
      onPrimary: p.onInk,
      surface: p.paper,
      onSurface: p.ink,
      error: p.danger,
    ),
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.paper,  // dropdown menus
    dividerColor: p.line,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.ink),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            side: BorderSide(color: p.ink),
          ),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return p.paper;
          return p.ink;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return p.ink;
          return p.onInk;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent), // Prevents the gray effect above
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.paper,
      indicatorColor: p.surface,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected) ? p.ink : p.muted,
      )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: states.contains(WidgetState.selected) ? p.ink : p.muted,
      )),
    ),
  );
}

/// Shared style for all "outline" buttons: paper background in the default state,
/// fills with color on hover/press, and appears grayed out when disabled.
/// [borderColor]/[textColor] control the color in the default state (default: ink);
/// [hoverColor] controls the fill color on hover (default: ink — use
/// kDanger for destructive actions like "Log out" or "Delete").
ButtonStyle hoverFillStyle({
  Color? borderColor,
  Color? textColor,
  Color? hoverColor,
}) {
  final border = borderColor ?? kInk;
  final text = textColor ?? kInk;
  final fillOnHover = hoverColor ?? kInk;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
    minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.2),
    ),
    side: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return BorderSide(color: kLine);
      return BorderSide(color: border);
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return kSurface;
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return fillOnHover;
      return kPaper;
    }),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return kMuted;
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return kOnInk;
      return text;
    }),
  );
}

/// Shared style for solid primary actions (Save, Create, Add): filled ink when
/// enabled, flat grey when disabled, like the web mockup.
ButtonStyle solidButtonStyle({Color? color}) {
  final fill = color ?? kInk;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
    minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
    elevation: const WidgetStatePropertyAll(0),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2)),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return palette.onDisabled;
      return kOnInk;
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return palette.disabledFill;
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
        return Color.lerp(fill, kPaper, 0.15);
      }
      return fill;
    }),
  );
}