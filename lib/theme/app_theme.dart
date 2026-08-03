import 'package:flutter/material.dart';

/// Central design tokens for Vyayam.
///
/// A calm, modern system: one confident indigo brand colour with harmonised
/// per-pillar accents, generous rounding, and quiet surfaces so content leads.
class AppTheme {
  AppTheme._();

  // Brand seed — calm, modern indigo. Drives the app's primary colour, so
  // selections, switches, sliders and the nav indicator all read as indigo
  // (not orange). Coral is kept as a warm *energy* accent, not the base tone.
  static const Color seed = Color(0xFF5B6CF0); // indigo (brand / primary)

  // Warm energy accent — used for the Exercise pillar, key CTAs and Chirp.
  static const Color energy = Color(0xFFFF5A3C); // coral

  // Per-pillar accents (consistent saturation/lightness so they feel related).
  static const Color exercise = energy; // coral — movement & warmth
  static const Color nutrition = Color(0xFF12B886); // fresh green
  static const Color rhythm = Color(0xFF0FB5A6); // calm teal
  static const Color yoga = Color(0xFF8B6BFF); // soft violet

  // The dark "stage" gradient used for hero surfaces (session stage, goal card).
  static const Color stageTop = Color(0xFF2B3352);
  static const Color stageBottom = Color(0xFF141927);

  // A neutral ink for headings — softer than pure black.
  static const Color ink = Color(0xFF1B1D28);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      surface: const Color(0xFFFAF7F5),
    );
    return _base(scheme, const Color(0xFFFAF7F5));
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    return _base(scheme, scheme.surface);
  }

  static ThemeData _base(ColorScheme scheme, Color bg) {
    final onSurface = scheme.onSurface;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
        space: 1,
      ),
    );
  }
}

/// Common spacing scale used across screens.
class Gap {
  Gap._();
  static const xs = SizedBox(height: 4, width: 4);
  static const s = SizedBox(height: 8, width: 8);
  static const m = SizedBox(height: 16, width: 16);
  static const l = SizedBox(height: 24, width: 24);
  static const xl = SizedBox(height: 32, width: 32);
}
