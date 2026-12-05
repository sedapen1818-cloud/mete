import 'package:flutter/material.dart';

const lacivert = Color(0xFF0B1220);
const kart = Color(0xFF111A2E);
const cizgi = Color(0xFF1E293B);
const mavi = Color(0xFF38BDF8);
const soluk = Color(0xFF94A3B8);

ThemeData koyuTema() {
  final cs = ColorScheme.fromSeed(
    seedColor: mavi,
    brightness: Brightness.dark,
    surface: lacivert,
    primary: mavi,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: lacivert,
    appBarTheme: const AppBarTheme(backgroundColor: lacivert, elevation: 0),
    cardTheme: CardThemeData(
      color: kart,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: cizgi)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kart,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
