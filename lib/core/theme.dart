import 'package:flutter/material.dart';

const themes = <String, (String, String, Color, Color)>{
  'pink': ('وردي', 'Rose', Color(0xFFC9628C), Color(0xFFFFF6F8)),
  'lavender': ('لافندر', 'Lavender', Color(0xFF7E63A8), Color(0xFFF7F4FC)),
  'green': ('أخضر', 'Sage', Color(0xFF5E8B6A), Color(0xFFF4F8F3)),
  'nude': ('نود', 'Nude', Color(0xFFA67C62), Color(0xFFFAF6F1)),
  'peach': ('خوخي', 'Peach', Color(0xFFD9785A), Color(0xFFFFF5F0)),
  'night': ('ليلي', 'Night', Color(0xFFB9A0E8), Color(0xFF17121F)),
};

const accents = [
  Color(0xFFB23A6F), Color(0xFF5B5FC7), Color(0xFF00897B),
  Color(0xFFC2185B), Color(0xFF8D6E63), Color(0xFFEF6C00),
];

ThemeData buildTheme(String id, bool dark, [int? accent]) {
  final (_, _, preset, paper) = themes[id] ?? themes['pink']!;
  final seed = accent == null ? preset : Color(accent);
  final isDark = dark || id == 'night';
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: isDark ? Brightness.dark : Brightness.light,
  );
  final background = isDark ? const Color(0xFF17121F) : paper;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(backgroundColor: background, centerTitle: true),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 50)),
    ),
  );
}
