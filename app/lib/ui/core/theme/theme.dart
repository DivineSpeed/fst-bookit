import "package:flutter/material.dart";

/// Material Design 3 theme configuration class.
///
/// [MaterialTheme] provides light and dark theme variants with a custom text theme.
/// It uses Material 3 design principles and color schemes.
class MaterialTheme {
  /// The custom text theme to be applied to the theme.
  final TextTheme textTheme;

  /// Creates a [MaterialTheme] with the given [textTheme].
  const MaterialTheme(this.textTheme);

  /// Returns the light color scheme for Material Design 3.
  static ColorScheme lightScheme() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xff342158),
      surfaceTint: Color(0xff67548e),
      onPrimary: Color(0xffffffff),
      primaryContainer: Color(0xff513f77),
      onPrimaryContainer: Color(0xffffffff),
      secondary: Color(0xff4e1832),
      onSecondary: Color(0xffffffff),
      secondaryContainer: Color(0xff71354f),
      onSecondaryContainer: Color(0xffffffff),
      tertiary: Color(0xff003139),
      onTertiary: Color(0xffffffff),
      tertiaryContainer: Color(0xff00515d),
      onTertiaryContainer: Color(0xffffffff),
      error: Color(0xff511a15),
      onError: Color(0xffffffff),
      errorContainer: Color(0xff763630),
      onErrorContainer: Color(0xffffffff),
      surface: Color(0xfffef7ff),
      onSurface: Color(0xff000000),
      onSurfaceVariant: Color(0xff000000),
      outline: Color(0xff2d2b33),
      outlineVariant: Color(0xff4a4851),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xff322f35),
      inversePrimary: Color(0xffd2bcfd),
      primaryFixed: Color(0xff513f77),
      onPrimaryFixed: Color(0xffffffff),
      primaryFixedDim: Color(0xff3a285f),
      onPrimaryFixedVariant: Color(0xffffffff),
      secondaryFixed: Color(0xff71354f),
      onSecondaryFixed: Color(0xffffffff),
      secondaryFixedDim: Color(0xff561f38),
      onSecondaryFixedVariant: Color(0xffffffff),
      tertiaryFixed: Color(0xff00515d),
      onTertiaryFixed: Color(0xffffffff),
      tertiaryFixedDim: Color(0xff003841),
      onTertiaryFixedVariant: Color(0xffffffff),
      surfaceDim: Color(0xffbcb7bf),
      surfaceBright: Color(0xfffef7ff),
      surfaceContainerLowest: Color(0xffffffff),
      surfaceContainerLow: Color(0xfff5eff7),
      surfaceContainer: Color(0xffe7e0e8),
      surfaceContainerHigh: Color(0xffd8d2da),
      surfaceContainerHighest: Color(0xffcac5cc),
    );
  }

  /// Builds a [ThemeData] with the light color scheme.
  ///
  /// Returns a complete [ThemeData] configured for light mode using
  /// the light color scheme and the custom text theme.
  ThemeData light() {
    return theme(lightScheme());
  }

  /// Returns the dark color scheme for Material Design 3.
  static ColorScheme darkScheme() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xfff6ecff),
      surfaceTint: Color(0xffd2bcfd),
      onPrimary: Color(0xff000000),
      primaryContainer: Color(0xffceb8f9),
      onPrimaryContainer: Color(0xff110031),
      secondary: Color(0xffffebf0),
      onSecondary: Color(0xff000000),
      secondaryContainer: Color(0xfffcacca),
      onSecondaryContainer: Color(0xff20000f),
      tertiary: Color(0xffd2f6ff),
      onTertiary: Color(0xff000000),
      tertiaryContainer: Color(0xff7fcedf),
      onTertiaryContainer: Color(0xff000d11),
      error: Color(0xffffece9),
      onError: Color(0xff000000),
      errorContainer: Color(0xffffaea5),
      onErrorContainer: Color(0xff220001),
      surface: Color(0xff151218),
      onSurface: Color(0xffffffff),
      onSurfaceVariant: Color(0xffffffff),
      outline: Color(0xfff3eef9),
      outlineVariant: Color(0xffc5c1cc),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xffe7e0e8),
      inversePrimary: Color(0xff503e76),
      primaryFixed: Color(0xffeaddff),
      onPrimaryFixed: Color(0xff000000),
      primaryFixedDim: Color(0xffd2bcfd),
      onPrimaryFixedVariant: Color(0xff18023c),
      secondaryFixed: Color(0xffffd9e4),
      onSecondaryFixed: Color(0xff000000),
      secondaryFixedDim: Color(0xffffb0cd),
      onSecondaryFixedVariant: Color(0xff2b0016),
      tertiaryFixed: Color(0xffa2eeff),
      onTertiaryFixed: Color(0xff000000),
      tertiaryFixedDim: Color(0xff83d2e3),
      onTertiaryFixedVariant: Color(0xff001418),
      surfaceDim: Color(0xff151218),
      surfaceBright: Color(0xff524f55),
      surfaceContainerLowest: Color(0xff000000),
      surfaceContainerLow: Color(0xff211f24),
      surfaceContainer: Color(0xff322f35),
      surfaceContainerHigh: Color(0xff3d3a40),
      surfaceContainerHighest: Color(0xff49454c),
    );
  }

  /// Builds a [ThemeData] with the dark color scheme.
  ///
  /// Returns a complete [ThemeData] configured for dark mode using
  /// the dark color scheme and the custom text theme.
  ThemeData dark() {
    return theme(darkScheme());
  }

  /// Builds a complete [ThemeData] with the given [ColorScheme].
  ///
  /// This method creates a [ThemeData] configured with:
  /// - Material Design 3 enabled
  /// - The provided [colorScheme]
  /// - The custom [textTheme] with colors adjusted to match the scheme
  /// - Appropriate scaffold and canvas background colors
  ThemeData theme(ColorScheme colorScheme) => ThemeData(
    useMaterial3: true,
    brightness: colorScheme.brightness,
    colorScheme: colorScheme,
    textTheme: textTheme.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    ),
    scaffoldBackgroundColor: colorScheme.surface,
    canvasColor: colorScheme.surface,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: TextStyle(color: colorScheme.primary),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colorScheme.primaryContainer),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colorScheme.primaryContainer, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colorScheme.errorContainer),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colorScheme.primaryContainer),
        borderRadius: BorderRadius.circular(8),
      ),
      disabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colorScheme.primaryContainer),
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}
