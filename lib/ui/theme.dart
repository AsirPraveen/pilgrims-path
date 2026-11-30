import 'package:material_ui/material_ui.dart';

/// Parchment-and-ink palette used throughout the game.
class Palette {
  static const parchment = Color(0xFFF6ECD6);
  static const parchmentDark = Color(0xFFEADBB8);
  static const ink = Color(0xFF3A2E26);
  static const inkSoft = Color(0xFF6E5B4C);
  static const gold = Color(0xFFC8962E);
  static const goldLight = Color(0xFFF1D58F);
  static const night = Color(0xFF1F3550);
  static const olive = Color(0xFF5E7D3A);
  static const crimson = Color(0xFFA63D32);
  static const locked = Color(0xFFBFB29A);
}

const verseFont = 'serif';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.gold,
    brightness: Brightness.light,
    surface: Palette.parchment,
    primary: Palette.night,
    secondary: Palette.gold,
    error: Palette.crimson,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.parchment,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Palette.ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: verseFont, fontSize: 22, fontWeight: FontWeight.w700, color: Palette.ink),
    ),
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.night,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.inkSoft),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
