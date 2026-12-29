import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../view_model/resources_view_model.dart';
import 'widgets/resource_form.dart';

import '../../../l10n/app_localizations.dart';

/// Screen for creating a new resource.
class AddResourceView extends StatefulWidget {
  static const String routeName = '/resources/add';
  const AddResourceView({super.key});

  @override
  State<AddResourceView> createState() => _AddResourceViewState();
}

class _AddResourceViewState extends State<AddResourceView> {
  ResourcesViewModel? _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel = context.read<ResourcesViewModel>();
      _viewModel!.addListener(_onViewModelChanged);
    });
  }

  @override
  void dispose() {
    _viewModel?.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    final error = _viewModel?.errorMessage;
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      _viewModel?.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResourcesViewModel>();
    final l10n = AppLocalizations.of(context)!;

    return ResourceForm(
      title: l10n.resAddTitle,
      submitLabel: l10n.resSaveButton,
      isLoading: viewModel.isLoading,
      onCancel: () => context.pop(),
      onSubmit: _onSubmit,
    );
  }

  Future<void> _onSubmit(ResourceFormPayload payload) async {
    final viewModel = context.read<ResourcesViewModel>();
    final created = await viewModel.addResource(
      name: payload.name,
      resourceTypeId: payload.resourceTypeId,
      status: payload.status,
      location: payload.location,
      imagePath: payload.imagePath,
      customFieldValues: payload.customFieldValues,
      blockedPeriods: payload.blockedPeriods,
      weeklySchedule: payload.weeklySchedule,
    );

    if (!mounted) return;

    if (created) {
      viewModel.consumeOperationCompleted();
      context.pop(true);
    }
  }
}
