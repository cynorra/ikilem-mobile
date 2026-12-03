import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// İkilem renk sistemi.
/// İki zıt taraf (A / B) uygulamanın kimliği: her yerde aynı iki renk.
class AppColors {
  static const a = Color(0xFFF2542D); // A tarafı: kızıl turuncu
  static const aDeep = Color(0xFFD9381E);
  static const b = Color(0xFF2F5BFF); // B tarafı: kobalt
  static const bDeep = Color(0xFF1D3ED8);
  static const gold = Color(0xFFF5B83D); // seri ve puan
  static const goldDeep = Color(0xFFB47800); // açık temada okunabilir altın
  static const success = Color(0xFF16A34A);

  static Color choice(String c) => c == 'A' ? a : b;

  static LinearGradient choiceGradient(String c) => LinearGradient(
        colors: c == 'A' ? const [a, aDeep] : const [b, bDeep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static Color goldFor(Brightness brightness) =>
      brightness == Brightness.light ? goldDeep : gold;
}

/// Uygulama tema modu yöneticisi (Sistem / Açık / Koyu).
class ThemeController extends ValueNotifier<ThemeMode> {
  static const _prefKey = 'app_theme_mode';

  ThemeController._() : super(ThemeMode.system);

  static final ThemeController instance = ThemeController._();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      value = switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      // Varsayılan sistem teması ile devam et.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (value == mode) return;
    value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await prefs.setString(_prefKey, raw);
    } catch (_) {
      // Tercih kaydedilemese bile mevcut oturumda uygulanır.
    }
  }
}

class AppTheme {
  static final lightTheme = _build(_light);
  static final darkTheme = _build(_dark);

  static const _light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF14161A),
    onPrimary: Color(0xFFF5F2EC),
    secondary: AppColors.a,
    onSecondary: Colors.white,
    error: Color(0xFFD93025),
    onError: Colors.white,
    surface: Color(0xFFF5F2EC),
    onSurface: Color(0xFF14161A),
    onSurfaceVariant: Color(0xFF6A6F7A),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Color(0xFFEFEBE3),
    surfaceContainerHigh: Color(0xFFE9E4DA),
    surfaceContainerHighest: Color(0xFFE4DFD5),
    outline: Color(0xFFB9B4A8),
    outlineVariant: Color(0xFFE4DFD5),
  );

  static const _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF4F1EA),
    onPrimary: Color(0xFF0E1014),
    secondary: AppColors.a,
    onSecondary: Colors.white,
    error: Color(0xFFFF6B5E),
    onError: Color(0xFF0E1014),
    surface: Color(0xFF0E1014),
    onSurface: Color(0xFFF4F1EA),
    onSurfaceVariant: Color(0xFF9AA1AE),
    surfaceContainerLowest: Color(0xFF0A0B0E),
    surfaceContainerLow: Color(0xFF171A21),
    surfaceContainer: Color(0xFF1B1F27),
    surfaceContainerHigh: Color(0xFF20242D),
    surfaceContainerHighest: Color(0xFF282D38),
    outline: Color(0xFF4A5060),
    outlineVariant: Color(0xFF2A2F3A),
  );

  static ThemeData _build(ColorScheme s) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: s,
      scaffoldBackgroundColor: s.surface,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: s.onSurface,
        displayColor: s.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: s.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: s.onSurface,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surfaceContainerLow,
        indicatorColor: s.surfaceContainerHighest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (st) => TextStyle(
            fontSize: 12,
            fontWeight: st.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (st) => IconThemeData(
            size: 23,
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: s.surfaceContainerLow,
        indicatorColor: s.surfaceContainerHighest,
        selectedIconTheme: IconThemeData(color: s.onSurface, size: 23),
        unselectedIconTheme:
            IconThemeData(color: s.onSurfaceVariant, size: 23),
        selectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: s.onSurface,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: s.onSurfaceVariant,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          foregroundColor: s.onSurface,
          side: BorderSide(color: s.outlineVariant, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
          color: s.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: s.onSurface, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: s.onSurface,
        contentTextStyle: TextStyle(color: s.surface, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: s.outlineVariant, space: 1, thickness: 1),
    );
  }
}
