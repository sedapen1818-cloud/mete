import 'package:flutter/material.dart';

const lacivert = Color(0xFFFFFFFF);
const kart = Color(0xFFF8FAFC);
const cizgi = Color(0xFFE2E8F0);
const mavi = Color(0xFF0369A1);
const soluk = Color(0xFF64748B);

ThemeData koyuTema() {
  final cs = ColorScheme.fromSeed(
    seedColor: mavi,
    brightness: Brightness.light,
    surface: lacivert,
    primary: mavi,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: lacivert,
    appBarTheme: const AppBarTheme(backgroundColor: lacivert, foregroundColor: Color(0xFF0F172A), elevation: 0, surfaceTintColor: lacivert),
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
