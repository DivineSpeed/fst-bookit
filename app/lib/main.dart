import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'routing/router.dart';
import 'ui/core/theme/app_fonts.dart';
import 'ui/core/theme/text_theme_builder.dart';
import 'ui/core/theme/theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = View.of(context).platformDispatcher.platformBrightness;

    TextTheme textTheme = createTextTheme(
      context: context,
      displayFontFamily: AppFonts.displayFont,
      bodyFontFamily: AppFonts.bodyFont,
    );

    MaterialTheme theme = MaterialTheme(textTheme);

    return MaterialApp.router(
      title: 'FST BookIT',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: brightness == Brightness.light ? theme.light() : theme.dark(),
      routerConfig: router,
    );
  }
}
