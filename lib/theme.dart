import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kInk = Color(0xFF111111);
const kLine = Color(0xFFDCDCD8);
const kMuted = Color(0xFF8A8A86);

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