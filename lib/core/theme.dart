import 'package:flutter/material.dart';

class SoundMineTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF121212),
      primaryColor: Colors.deepOrangeAccent,
      colorScheme: const ColorScheme.dark(
        primary: Colors.deepOrangeAccent,
        surface: Color(0xFF1E1E1E),
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }
}