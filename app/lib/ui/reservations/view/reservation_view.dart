import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_model/reservation_view_model.dart';
import 'admin_reservation_view.dart';
import 'teacher_club_reservation_view.dart';

class ReservationView extends StatelessWidget {
  /// /reservation
  static const routeName = '/reservation';
  const ReservationView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservationViewModel>();

    if (!viewModel.hasAttemptedInitialRoleLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<ReservationViewModel>().ensureRoleLoaded();
      });
    }

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        context.read<ReservationViewModel>().clearError();
      });
    }

    if (viewModel.isLoadingRole && viewModel.role == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.isAdmin) {
      return const AdminReservationView();
    }

    return const TeacherClubReservationView();
  }
}
