import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_model/issue_view_model.dart';
import 'admin_issue_view.dart';
import 'teacher_club_issue_view.dart';

/// Issues tab entry point.
///
/// Reads the user's role via [IssueViewModel] and renders the
/// appropriate role-specific issues screen — mirroring [ReservationView].
class IssueView extends StatelessWidget {
  /// Route name for GoRouter registration.
  static const routeName = '/issues';

  const IssueView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<IssueViewModel>();

    if (!viewModel.hasAttemptedInitialRoleLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<IssueViewModel>().ensureRoleLoaded();
      });
    }

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        context.read<IssueViewModel>().clearError();
      });
    }

    Widget content;

    if (viewModel.isLoadingRole && viewModel.role == null) {
      content = const Center(child: CircularProgressIndicator());
    } else if (viewModel.isAdmin) {
      content = const AdminIssueView();
    } else {
      content = const TeacherClubIssueView();
    }

    return Scaffold(
      appBar: viewModel.isAdmin
          ? AppBar(
              automaticallyImplyLeading: true,
            )
          : null,
      body: content,
    );
  }
}
