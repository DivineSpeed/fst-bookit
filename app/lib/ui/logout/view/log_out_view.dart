import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_model/log_out_view_model.dart';

class LogOutView extends StatelessWidget {
  const LogOutView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LogOutViewModel>();

    // Show snackbar reactively when error changes
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error)));
          viewModel.clearError();
        }
      });
    }

    return FilledButton.icon(
      onPressed: viewModel.isLoading ? null : viewModel.logOut,
      icon: const Icon(Icons.logout),
      label: viewModel.isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              'Log Out',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white),
            ),
    );
  }
}
