import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/resource/resource_model.dart';
import '../view_model/resources_view_model.dart';
import 'widgets/resource_form.dart';

import '../../../l10n/app_localizations.dart';

/// Screen for editing an existing resource.
class EditResourceView extends StatefulWidget {
  static const String routeName = '/resources/edit';
  final ResourceModel resource;

  const EditResourceView({super.key, required this.resource});

  @override
  State<EditResourceView> createState() => _EditResourceViewState();
}

class _EditResourceViewState extends State<EditResourceView> {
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
      title: l10n.resEditTitle,
      submitLabel: l10n.resUpdateButton,
      isLoading: viewModel.isLoading,
      initialResource: widget.resource,
      onCancel: () => context.pop(),
      onSubmit: _onSubmit,
    );
  }

  Future<void> _onSubmit(ResourceFormPayload payload) async {
    final resourceId = widget.resource.id;
    if (resourceId == null || resourceId.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.resMissingId)),
        );
      }
      return;
    }

    final viewModel = context.read<ResourcesViewModel>();
    final updated = await viewModel.updateResource(
      resourceId: resourceId,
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

    if (updated) {
      viewModel.consumeOperationCompleted();
      context.pop(true);
    }
  }
}
