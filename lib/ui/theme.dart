import 'package:material_ui/material_ui.dart';

const mintaMint = Color(0xFF1FA67A);

ThemeData mintaTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: mintaMint, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

/// Warna makna uang: hijau untuk masuk, merah untuk keluar.
extension MintaColors on ColorScheme {
  Color get income => brightness == Brightness.dark ? const Color(0xFF5FD3A5) : const Color(0xFF0F8A5F);
  Color get expense => brightness == Brightness.dark ? const Color(0xFFFF8A80) : const Color(0xFFC62828);
  Color get warning => brightness == Brightness.dark ? const Color(0xFFFFCA28) : const Color(0xFFB26A00);
}
