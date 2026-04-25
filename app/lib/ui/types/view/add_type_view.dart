import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/type/resource_type_model.dart';
import '../../../l10n/app_localizations.dart';
import '../view_model/types_view_model.dart';
import 'widgets/resource_type_form.dart';

/// Screen for creating a new resource type.
class AddTypeView extends StatefulWidget {
  /// Route path for add resource type screen.
  static const String routeName = '/types/add';
  const AddTypeView({super.key});

  @override
  State<AddTypeView> createState() => _AddTypeViewState();
}

class _AddTypeViewState extends State<AddTypeView> {
  /// Shared types view model used to submit create operation.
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
      title: l10n.typeFormCreateTitle,
      submitLabel: l10n.typeFormSave,
      isLoading: viewModel.isLoading,
      onCancel: () => context.pop(),
      onSubmit: _onSubmit,
    );
  }

  /// Submits the new type and returns it to the previous route on success.
  Future<void> _onSubmit(ResourceTypeModel resourceType) async {
    final viewModel = context.read<TypesViewModel>();
    await viewModel.addResourceType(resourceType);

    if (!mounted) {
      return;
    }

    if (viewModel.operationCompleted) {
      viewModel.consumeOperationCompleted();
      context.pop(resourceType);
    }
  }
}
