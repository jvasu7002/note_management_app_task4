import 'package:flutter/material.dart';

/// Note background color palette (soft, Keep-inspired pastels).
///
/// [NoteColors.colorFor] also provides a dark-mode variant so note cards
/// stay readable in both themes.
class NoteColors {
  const NoteColors._();

  /// Palette used in light mode. Index 0 is the default note color.
  static const List<Color> lightPalette = <Color>[
    Color(0xFFFFFFFF), // default (white)
    Color(0xFFE4E7FD), // indigo
    Color(0xFFEDE3FD), // purple
    Color(0xFFFCE4F1), // pink
    Color(0xFFFFF2D6), // amber
    Color(0xFFDDF6E9), // green
    Color(0xFFDAF3F7), // teal
    Color(0xFFE1EDFF), // blue
  ];

  /// Palette used in dark mode (muted, dark tints of the same hues).
  static const List<Color> darkPalette = <Color>[
    Color(0xFF23232C), // default
    Color(0xFF2A2F4E), // indigo
    Color(0xFF332A4B), // purple
    Color(0xFF3F2A3A), // pink
    Color(0xFF3F3727), // amber
    Color(0xFF24392F), // green
    Color(0xFF20353A), // teal
    Color(0xFF232F45), // blue
  ];

  /// Number of selectable note colors.
  static int get count => lightPalette.length;

  /// Resolves a stored color index to a [Color] for the given [brightness].
  static Color colorFor(int index, Brightness brightness) {
    final palette = brightness == Brightness.dark ? darkPalette : lightPalette;
    final safeIndex = (index < 0 || index >= palette.length) ? 0 : index;
    return palette[safeIndex];
  }
}

/// Central theme definitions for NoteNest (Material 3, light + dark).
///
/// Deep indigo/purple primary color, soft off-white background, white cards
/// with subtle shadows and dark charcoal text.
class AppTheme {
  const AppTheme._();

  /// Deep indigo - the seed color of the whole color scheme.
  static const Color seedColor = Color(0xFF4F46E5);

  /// Soft purple accent used for highlights.
  static const Color accentColor = Color(0xFF8B7CF6);

  /// Light-mode background: soft off-white.
  static const Color lightBackground = Color(0xFFF6F6FB);

  /// Dark-mode background.
  static const Color darkBackground = Color(0xFF121218);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final background = isDark ? darkBackground : lightBackground;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isDark ? scheme.surfaceContainerHighest : Colors.white,
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.30),
        selectionHandleColor: scheme.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? scheme.inverseSurface : scheme.onSurface,
        contentTextStyle: TextStyle(color: scheme.onInverseSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
