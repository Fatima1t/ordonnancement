import 'package:flutter/material.dart';

/// Palette et thème global de l'application.
abstract final class AppPalette {
  static const Color slate950 = Color(0xFF020617);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate50 = Color(0xFFF8FAFC);

  static const Color amber500 = Color(0xFFF59E0B);
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber100 = Color(0xFFFEF3C7);

  static const Color teal600 = Color(0xFF0D9488);
  static const Color teal50 = Color(0xFFF0FDFA);

  static const Color violet600 = Color(0xFF7C3AED);
  static const Color rose600 = Color(0xFFE11D48);
  static const Color emerald600 = Color(0xFF059669);
}

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.infoSurface,
    required this.success,
    required this.modeTemps,
    required this.modeEquilibre,
    required this.modeEnergie,
  });

  final Color heroGradientStart;
  final Color heroGradientEnd;
  final Color infoSurface;
  final Color success;
  final Color modeTemps;
  final Color modeEquilibre;
  final Color modeEnergie;

  static const AppColors light = AppColors(
    heroGradientStart: AppPalette.slate900,
    heroGradientEnd: AppPalette.slate800,
    infoSurface: AppPalette.amber100,
    success: AppPalette.emerald600,
    modeTemps: Color(0xFF3B82F6),
    modeEquilibre: AppPalette.violet600,
    modeEnergie: AppPalette.teal600,
  );

  @override
  AppColors copyWith({
    Color? heroGradientStart,
    Color? heroGradientEnd,
    Color? infoSurface,
    Color? success,
    Color? modeTemps,
    Color? modeEquilibre,
    Color? modeEnergie,
  }) {
    return AppColors(
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      infoSurface: infoSurface ?? this.infoSurface,
      success: success ?? this.success,
      modeTemps: modeTemps ?? this.modeTemps,
      modeEquilibre: modeEquilibre ?? this.modeEquilibre,
      modeEnergie: modeEnergie ?? this.modeEnergie,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

extension AppThemeContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
  ColorScheme get colors => Theme.of(this).colorScheme;
}

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppPalette.slate900,
      onPrimary: Colors.white,
      secondary: AppPalette.amber500,
      onSecondary: AppPalette.slate950,
      tertiary: AppPalette.teal600,
      onTertiary: Colors.white,
      surface: AppPalette.slate50,
      onSurface: AppPalette.slate900,
      error: AppPalette.rose600,
      onError: Colors.white,
      surfaceContainerHighest: Colors.white,
      outline: AppPalette.slate200,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.slate100,
      extensions: const [AppColors.light],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: AppPalette.slate900,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.slate200),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.amber500,
          foregroundColor: AppPalette.slate950,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppPalette.slate900,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.slate900,
          side: const BorderSide(color: AppPalette.slate200, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppPalette.amber500,
        thumbColor: AppPalette.slate900,
        overlayColor: AppPalette.amber500.withValues(alpha: 0.12),
        inactiveTrackColor: AppPalette.slate200,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.slate900,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: const DividerThemeData(color: AppPalette.slate200, thickness: 1),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppPalette.slate900,
        collapsedIconColor: AppPalette.slate600,
        textColor: AppPalette.slate900,
        collapsedTextColor: AppPalette.slate900,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: false,
        filled: true,
        fillColor: AppPalette.slate50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.amber500, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.rose600),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: const TextStyle(color: AppPalette.slate600, fontWeight: FontWeight.w500),
        floatingLabelStyle: const TextStyle(
          color: AppPalette.slate900,
          fontWeight: FontWeight.w600,
          backgroundColor: AppPalette.slate50,
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppPalette.slate900,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppPalette.slate900,
        ),
        bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: AppPalette.slate600),
        bodySmall: TextStyle(fontSize: 12, height: 1.4, color: AppPalette.slate500),
      ),
    );
  }
}
