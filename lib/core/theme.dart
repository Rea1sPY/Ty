import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF070B1A);
  static const bg2 = Color(0xFF0C1330);
  static const panel = Color(0xFF111A3A);
  static const line = Color(0xFF26335F);
  static const text = Color(0xFFEAF1FF);
  static const muted = Color(0xFF8F9CC4);
  static const cyan = Color(0xFF22D8FF);
  static const green = Color(0xFF34E39A);
  static const amber = Color(0xFFFFC043);
  static const red = Color(0xFFFF4D67);
  static const violet = Color(0xFF8E6BFF);
}

const String kFont = 'Vazirmatn';

TextStyle ts(double size, {Color color = C.text, FontWeight w = FontWeight.w500, double? h, double? ls}) =>
    TextStyle(fontFamily: kFont, fontSize: size, color: color, fontWeight: w, height: h ?? 1.35, letterSpacing: ls);

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(primary: C.cyan, secondary: C.amber, surface: C.panel, error: C.red),
    textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text, fontFamily: kFont),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0x33000000),
      border: b(C.line),
      enabledBorder: b(C.line),
      focusedBorder: b(C.cyan, 1.5),
      labelStyle: const TextStyle(color: C.muted, fontFamily: kFont),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.panel,
      contentTextStyle: ts(13),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
