import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/type/resource_type_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/pagination_bar.dart';
import '../../core/shared/resource_type_card.dart';
import '../view_model/types_view_model.dart';
import 'add_type_view.dart';
import 'edit_type_view.dart';
import 'type_detail_view.dart';
import 'widgets/type_dialogs.dart';

/// Displays a paginated list of resource types with search and navigation.
class TypesView extends StatefulWidget {
  /// /types.
  static const String routeName = '/types';
  const TypesView({super.key});

  @override
  State<TypesView> createState() => _TypesViewState();
}

class _TypesViewState extends State<TypesView> {
  /// Controls the search text used to submit filtered resource type queries.
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Fetch the first page only if data hasn't been loaded yet
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final viewModel = context.read<TypesViewModel>();
      if (viewModel.resourceTypes.isEmpty && !viewModel.isLoading) {
        viewModel.fetchResourceTypes();
      }
    });
  }

  @override
  /// Disposes local controllers owned by this state.
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Displays a non-dismissible loading dialog for ongoing destructive actions.
  void _showBlockingLoadingDialog(String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BlockingProgressDialog(message: message),
    );
  }

  /// Executes delete flow with confirmation, conflict handling, and force option.
  Future<void> _handleDeleteType(ResourceTypeModel type) async {
    final l10n = AppLocalizations.of(context)!;
    final typeId = type.id;
    if (typeId == null || typeId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.typesDeleteMissingId),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DeleteTypeConfirmationDialog(
        title: l10n.typesDeleteConfirmTitle,
        message: l10n.typesDeleteConfirmMessage(type.name),
        cancelLabel: l10n.typesDeleteCancel,
        confirmLabel: l10n.typesDeleteConfirm,
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    _showBlockingLoadingDialog(l10n.typesDeleteInProgress);
    final viewModel = context.read<TypesViewModel>();
    final result = await viewModel.deleteResourceType(resourceTypeId: typeId);

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (!mounted) {
      return;
    }

    if (result.success) {
      final deletedCounts = result.deletedCounts;
      final suffix = deletedCounts == null
          ? ''
          : l10n.typesDeleteCascadeSummary(
              deletedCounts['resources'] ?? 0,
              deletedCounts['reservations'] ?? 0,
              deletedCounts['issueReports'] ?? 0,
              deletedCounts['notifications'] ?? 0,
            );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${result.message}$suffix')),
      );
      return;
    }

    if (result.requiresForce) {
      final force = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => DeleteTypeRelatedDataDialog(
          title: l10n.typesDeleteRelatedDataTitle,
          message: l10n.typesDeleteRelatedDataMessage(
            result.message.split(',').first,
          ),
          keepLabel: l10n.typesDeleteKeepType,
          forceLabel: l10n.typesDeleteForce,
        ),
      );

      if (force == true && mounted) {
        _showBlockingLoadingDialog(l10n.typesDeleteForceInProgress);
        final forcedResult = await viewModel.deleteResourceType(
          resourceTypeId: typeId,
          force: true,
        );

        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop();
        }

        if (!mounted) {
          return;
        }

        final deletedCounts = forcedResult.deletedCounts;
        final suffix = deletedCounts == null
            ? ''
            : l10n.typesDeleteCascadeSummary(
                deletedCounts['resources'] ?? 0,
                deletedCounts['reservations'] ?? 0,
                deletedCounts['issueReports'] ?? 0,
                deletedCounts['notifications'] ?? 0,
              );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${forcedResult.message}$suffix')),
        );
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TypesViewModel>();
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final types = viewModel.resourceTypes;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        elevation: 2,
        onPressed: () => context.push(AddTypeView.routeName),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,

      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search bar
            SearchBar(
              controller: _searchController,
              backgroundColor: WidgetStateProperty.all(Colors.grey[100]),
              elevation: WidgetStateProperty.all(2),
              leading: const Icon(Icons.search),
              trailing: [
                IconButton(
                  onPressed: () async {
                    final hadText = _searchController.text.trim().isNotEmpty;
                    _searchController.clear();
                    if (!hadText) {
                      return;
                    }
                    await viewModel.fetchResourceTypes(
                      page: 1,
                      searchQuery: '',
                    );
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(horizontal: 16),
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              hintText: l10n.typesSearchHint,
              hintStyle: WidgetStateProperty.all(
                textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              onSubmitted: (value) async {
                await viewModel.fetchResourceTypes(
                  page: 1,
                  searchQuery: value,
                );
              },
              onChanged: (value) async {
                if (value.trim().isEmpty &&
                    viewModel.activeSearchQuery.isNotEmpty) {
                  await viewModel.fetchResourceTypes(
                    page: 1,
                    searchQuery: '',
                  );
                }
              },
            ),
            // Section header
            Text(l10n.typesSectionClassification, style: textTheme.titleSmall),
            Text(l10n.typesSectionCataloged, style: textTheme.headlineMedium),
            // Scrollable cards area
            Expanded(
              child: viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : viewModel.errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 12,
                        children: [
                          Text(
                            viewModel.errorMessage!,
                            style: textTheme.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => viewModel.fetchResourceTypes(
                              page: viewModel.currentPage,
                            ),
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.typesRetry),
                          ),
                        ],
                      ),
                    )
                  : types.isEmpty
                  ? Center(
                      child: Text(
                        l10n.typesEmpty,
                        style: textTheme.bodyLarge,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: types.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final type = types[index];
                        return ResourceTypeCard(
                          type: type,
                          onTap: () {
                            context.push(
                              TypeDetailView.routeName,
                              extra: type,
                            );
                          },
                          onEdit: () {
                            context.push(
                              EditTypeView.routeName,
                              extra: type,
                            );
                          },
                          onDelete: () async {
                            await _handleDeleteType(type);
                          },
                        );
                      },
                    ),
            ),
            // Pagination bar
            if (!viewModel.isLoading && viewModel.totalPages > 1)
              PaginationBar(
                currentPage: viewModel.currentPage,
                totalPages: viewModel.totalPages,
                onPageSelected: (page) =>
                    viewModel.fetchResourceTypes(page: page),
              ),
          ],
        ),
      ),
    );
  }
}
