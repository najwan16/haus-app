import 'package:flutter/material.dart';

const sea = Color(0xFF157DA6);
const ink = Color(0xFF17364A);
const mist = Color(0xFFF4F9FB);
const mint = Color(0xFFDFEFEF);

ThemeData hausTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: sea, brightness: Brightness.light,
      surface: Colors.white, primary: sea);
  return ThemeData(
    useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: mist,
    appBarTheme: const AppBarTheme(backgroundColor: mist, foregroundColor: ink,
        elevation: 0, centerTitle: false),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: ink),
      titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink),
      titleMedium: TextStyle(fontWeight: FontWeight.w700, color: ink),
      bodyMedium: TextStyle(fontSize: 15, height: 1.4, color: ink)),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: sea, width: 1.5))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
      backgroundColor: sea, foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
  );
}
