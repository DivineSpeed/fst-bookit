import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/type/resource_type_model.dart';
import '../../../l10n/app_localizations.dart';
import '../view_model/types_view_model.dart';
import 'widgets/resource_type_form.dart';

/// Screen for editing an existing resource type.
class EditTypeView extends StatefulWidget {
  /// Route path for edit resource type screen.
  static const String routeName = '/types/edit';

  const EditTypeView({required this.resourceType, super.key});

  /// Existing resource type used to prefill the form and target the update.
  final ResourceTypeModel resourceType;

  @override
  State<EditTypeView> createState() => _EditTypeViewState();
}

class _EditTypeViewState extends State<EditTypeView> {
  /// Shared types view model used to submit update operation.
  TypesViewModel? _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel = context.read<TypesViewModel>();
      _viewModel!.addListener(_onViewModelChanged);
    });
  }

  @override
  void dispose() {
    _viewModel?.removeListener(_onViewModelChanged);
    super.dispose();
  }

  /// Shows operation errors as snack bars and clears consumed error state.
  void _onViewModelChanged() {
    final error = _viewModel?.errorMessage;
    if (error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      _viewModel?.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TypesViewModel>();
    final l10n = AppLocalizations.of(context)!;

    return ResourceTypeForm(
      title: l10n.typeFormEditTitle,
      submitLabel: l10n.typeFormUpdate,
      isLoading: viewModel.isLoading,
      initialType: widget.resourceType,
      onCancel: () => context.pop(),
      onSubmit: _onSubmit,
    );
  }

  /// Updates the selected type and handles success or conflict responses.
  Future<void> _onSubmit(ResourceTypeModel updatedResourceType) async {
    final l10n = AppLocalizations.of(context)!;
    final resourceTypeId = widget.resourceType.id;
    if (resourceTypeId == null || resourceTypeId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.typeEditMissingId)),
        );
      }
      return;
    }

    final viewModel = context.read<TypesViewModel>();
    final result = await viewModel.updateResourceType(
      resourceTypeId: resourceTypeId,
      resourceType: updatedResourceType,
    );

    if (!mounted) {
      return;
    }

    if (result.success) {
      viewModel.consumeOperationCompleted();
      context.pop(updatedResourceType.copyWith(id: resourceTypeId));
      return;
    }

    if (result.blockedByResources) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.typeEditBlockedTitle),
          content: Text(result.message),
          actions: [
            FilledButton.tonal(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
    }
  }
}
