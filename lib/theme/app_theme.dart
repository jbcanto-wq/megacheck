import 'package:material_ui/material_ui.dart';

class MegaColors {
  MegaColors._();

  static const Color primary = Color(0xFF009739); // Mega-Sena classic emerald
  static const Color primaryDark = Color(0xFF065F31);
  static const Color deepForest = Color(0xFF043D20);
  static const Color emeraldLight = Color(0xFF22B864);
  static const Color gold = Color(0xFFF5A623);
  static const Color goldDark = Color(0xFFB4690E);
  static const Color goldSoft = Color(0xFFFFF4DC);
  static const Color danger = Color(0xFFD93025);
  static const Color dangerSoft = Color(0xFFFCE8E6);
  static const Color info = Color(0xFF1D6FA5);

  static const Color bgLight = Color(0xFFF2F6F3);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color bgDark = Color(0xFF0B120E);
  static const Color cardDark = Color(0xFF141F18);
  static const Color cardDarkElevated = Color(0xFF1B2A21);
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MegaColors.primary,
    brightness: Brightness.light,
    primary: MegaColors.primary,
    onPrimary: Colors.white,
    secondary: MegaColors.gold,
    onSecondary: Color(0xFF2B1B00),
    surface: MegaColors.cardLight,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MegaColors.bgLight,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: MegaColors.bgLight,
      foregroundColor: Color(0xFF0E2116),
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: Color(0xFF0E2116),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: MegaColors.cardLight,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE0EAE3), width: 1),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: MegaColors.primary.withValues(alpha: 0.14),
      elevation: 3,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? MegaColors.primaryDark : const Color(0xFF5A6B60),
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? MegaColors.primary : const Color(0xFF5A6B60),
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD2DFD6)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD2DFD6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: MegaColors.primary, width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MegaColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MegaColors.primaryDark,
        side: const BorderSide(color: MegaColors.primary),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MegaColors.emeraldLight,
    brightness: Brightness.dark,
    primary: MegaColors.emeraldLight,
    onPrimary: Color(0xFF032310),
    secondary: MegaColors.gold,
    onSecondary: Color(0xFF2B1B00),
    surface: MegaColors.cardDark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MegaColors.bgDark,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: MegaColors.bgDark,
      foregroundColor: Color(0xFFE9F5EC),
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: Color(0xFFE9F5EC),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: MegaColors.cardDark,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF233529), width: 1),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF101913),
      indicatorColor: MegaColors.emeraldLight.withValues(alpha: 0.2),
      elevation: 3,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? MegaColors.emeraldLight : const Color(0xFF91A698),
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? MegaColors.emeraldLight : const Color(0xFF91A698),
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MegaColors.cardDarkElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2B4133)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2B4133)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: MegaColors.emeraldLight,
          width: 1.8,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MegaColors.emeraldLight,
        foregroundColor: const Color(0xFF032310),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MegaColors.emeraldLight,
        side: const BorderSide(color: MegaColors.emeraldLight),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
