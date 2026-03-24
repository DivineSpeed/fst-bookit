import 'package:flutter/material.dart';

import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';

class ContinueWithGoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const ContinueWithGoogleButton({required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      ),
      icon: Image.asset(
        Assets.googleLogo,
        height: 24,
        width: 24,
        color: Colors.white,
      ),
      label: Text(l10n.signUpContinueWithGoogle),
    );
  }
}
