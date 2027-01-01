import 'package:flutter/material.dart';

class AppTheme {
  static const primary = Color(0xFF6C5CE7);
  static const accent = Color(0xFF00CEC9);
  static const background = Color(0xFF0F1020);
  static const card = Color(0xFF1C1E36);
  static const textMain = Color(0xFFF5F6FA);
  static const textSoft = Color(0xFFA4A8C4);

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: accent,
          surface: card,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: textMain,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
