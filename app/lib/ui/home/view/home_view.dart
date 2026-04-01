import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_model/home_view_model.dart';
import 'admin_home.dart';
import 'teacher_club_home.dart';

class HomeView extends StatelessWidget {
  static const routeName = '/home';
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HomeViewModel>();

    if (!viewModel.hasAttemptedInitialRoleLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<HomeViewModel>().ensureRoleLoaded();
      });
    }

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        context.read<HomeViewModel>().clearError();
      });
    }

    if (viewModel.isLoadingRole && viewModel.role == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.isAdmin) {
      return const AdminHome();
    }

    return const TeacherClubHome();
  }
}
