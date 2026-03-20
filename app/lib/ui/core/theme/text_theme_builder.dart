import 'package:flutter/material.dart';
import 'app_fonts.dart';

/// Creates a customized [TextTheme] with separate font families for display and body text.
///
/// This function builds a [TextTheme] by applying specified font families to different
/// text styles. Display styles (headlines, titles) use [displayFontFamily], while body
/// and label styles use [bodyFontFamily].
///
/// The function retrieves the base text theme from the given [context] and applies
/// the custom font families to create a cohesive typography hierarchy suitable for
/// Material Design applications.
///
/// Parameters:
///   - [context]: The build context used to retrieve the base text theme from the current theme.
///   - [displayFontFamily]: The font family for display text styles (headlines, titles).
///     Defaults to [AppFonts.displayFont] ("Montserrat").
///   - [bodyFontFamily]: The font family for body and label text styles.
///     Defaults to [AppFonts.bodyFont] ("OpenSans").
///
/// Returns:
///   A [TextTheme] with customized font families applied to all text styles.
///
TextTheme createTextTheme({
  required BuildContext context,
  String displayFontFamily = AppFonts.displayFont,
  String bodyFontFamily = AppFonts.bodyFont,
}) {
  TextTheme baseTextTheme = Theme.of(context).textTheme;

  // Create display text theme with provided font family
  TextTheme displayTextTheme = baseTextTheme.copyWith(
    displayLarge: baseTextTheme.displayLarge?.copyWith(
      fontFamily: displayFontFamily,
    ),
    displayMedium: baseTextTheme.displayMedium?.copyWith(
      fontFamily: displayFontFamily,
    ),
    displaySmall: baseTextTheme.displaySmall?.copyWith(
      fontFamily: displayFontFamily,
    ),
    headlineLarge: baseTextTheme.headlineLarge?.copyWith(
      fontFamily: displayFontFamily,
    ),
    headlineMedium: baseTextTheme.headlineMedium?.copyWith(
      fontFamily: displayFontFamily,
    ),
    headlineSmall: baseTextTheme.headlineSmall?.copyWith(
      fontFamily: displayFontFamily,
    ),
    titleLarge: baseTextTheme.titleLarge?.copyWith(
      fontFamily: displayFontFamily,
    ),
    titleMedium: baseTextTheme.titleMedium?.copyWith(
      fontFamily: displayFontFamily,
    ),
    titleSmall: baseTextTheme.titleSmall?.copyWith(
      fontFamily: displayFontFamily,
    ),
  );

  // Create body text theme with provided font family
  TextTheme bodyTextTheme = baseTextTheme.copyWith(
    bodyLarge: baseTextTheme.bodyLarge?.copyWith(fontFamily: bodyFontFamily),
    bodyMedium: baseTextTheme.bodyMedium?.copyWith(fontFamily: bodyFontFamily),
    bodySmall: baseTextTheme.bodySmall?.copyWith(fontFamily: bodyFontFamily),
    labelLarge: baseTextTheme.labelLarge?.copyWith(fontFamily: bodyFontFamily),
    labelMedium: baseTextTheme.labelMedium?.copyWith(
      fontFamily: bodyFontFamily,
    ),
    labelSmall: baseTextTheme.labelSmall?.copyWith(fontFamily: bodyFontFamily),
  );

  // Merge themes: display gets displayFontFamily, body/labels get bodyFontFamily
  TextTheme textTheme = displayTextTheme.copyWith(
    bodyLarge: bodyTextTheme.bodyLarge,
    bodyMedium: bodyTextTheme.bodyMedium,
    bodySmall: bodyTextTheme.bodySmall,
    labelLarge: bodyTextTheme.labelLarge,
    labelMedium: bodyTextTheme.labelMedium,
    labelSmall: bodyTextTheme.labelSmall,
  );
  return textTheme;
}
