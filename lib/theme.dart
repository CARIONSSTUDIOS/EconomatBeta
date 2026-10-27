import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kInk = Color(0xFF111111);
const kLine = Color(0xFFDCDCD8);
const kMuted = Color(0xFF8A8A86);
const kFaint = Color(0xFFB6B6B2); // web --faint (lowest alert priority)
const kStable = Color(0xFF3B7D57); // web --stable (active supplier dot)
const kDanger = Color(0xFFA44333);
const kPending = Color(0xFFD99A3B);

ThemeData buildTheme() {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: kLine),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kInk).copyWith(primary: kInk),
    scaffoldBackgroundColor: const Color(0xFFFCFBF9),
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme),
    inputDecorationTheme: const InputDecorationTheme(
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: kInk),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            side: BorderSide(color: kInk),
          ),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return Colors.white;
          return kInk;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return kInk;
          return Colors.white;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent), // Prevents the gray effect above
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFF4F4F2),
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected) ? kInk : kMuted,
      )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: states.contains(WidgetState.selected) ? kInk : kMuted,
      )),
    ),
  );
}

/// Shared style for all "outline" buttons: white background in the default state,
/// fills with color on hover/press (with white text), and appears grayed out when disabled.
/// [borderColor]/[textColor] control the color in the default state; [hoverColor]
/// controls the fill color on hover (defaults to 'kInk' — use
/// 'kDanger' for destructive actions like "Log out" or "Delete").
ButtonStyle hoverFillStyle({
  Color borderColor = kInk,
  Color textColor = kInk,
  Color? hoverColor,
}) {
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
      if (states.contains(WidgetState.disabled)) return const BorderSide(color: kLine);
      return BorderSide(color: borderColor);
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return const Color(0xFFF4F4F2);
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return fillOnHover;
      return Colors.white;
    }),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return kMuted;
      if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return Colors.white;
      return textColor;
    }),
  );
}

/// Shared style for solid primary actions (Save, Create, Add): filled ink when
/// enabled, flat grey when disabled, like the web mockup.
ButtonStyle solidButtonStyle({Color color = kInk}) => ButtonStyle(
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
  minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
  shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  elevation: const WidgetStatePropertyAll(0),
  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2)),
  foregroundColor: const WidgetStatePropertyAll(Colors.white),
  backgroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return const Color(0xFFA3A3A0);
    if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
      return Color.lerp(color, Colors.white, 0.15);
    }
    return color;
  }),
);