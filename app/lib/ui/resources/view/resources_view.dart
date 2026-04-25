import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/pagination_bar.dart';
import '../view_model/resources_view_model.dart';
import '../widgets/resource_card.dart';
import 'add_resource_view.dart';


import '../../reservations/view/reservation_form_sheet.dart';
import '../../reservations/view_model/teacher_club_reservation_view_model.dart';
import '../../navbar/view_model/navbar_view_model.dart';

/// Displays a paginated, filterable list of resources.
class ResourcesView extends StatefulWidget {
  static const String routeName = '/resources';
  const ResourcesView({super.key});

  @override
  State<ResourcesView> createState() => _ResourcesViewState();
}

class _ResourcesViewState extends State<ResourcesView> {
  final TextEditingController _searchController = TextEditingController();
  ResourceStatus? _selectedStatusFilter;

  Future<void> _fetchResources(
    ResourcesViewModel viewModel, {
    int page = 1,
    bool forceRefresh = false,
    String? searchQuery,
  }) {
    return viewModel.fetchResources(
      page: page,
      forceRefresh: forceRefresh,
      searchQuery: searchQuery,
      status: _selectedStatusFilter,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<ResourcesViewModel>();
      if (vm.resources.isEmpty && !vm.isLoading) {
        _fetchResources(vm, page: 1);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResourcesViewModel>();
    final resources = viewModel.resources;
    final isAdmin = viewModel.isAdmin;
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              elevation: 2,
              onPressed: () async {
                final result = await context.push(AddResourceView.routeName);
                if (result != null && mounted) {
                  await _fetchResources(
                    context.read<ResourcesViewModel>(),
                    page: 1,
                    forceRefresh: true,
                  );
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
      floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -- Search bar --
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
                    if (hadText) {
                      await _fetchResources(
                        viewModel,
                        page: 1,
                        searchQuery: '',
                      );
                    }
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(horizontal: 16),
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              hintText: l10n.resSearchHint,
              hintStyle: WidgetStateProperty.all(
                textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              onSubmitted: (v) =>
                  _fetchResources(viewModel, page: 1, searchQuery: v),
              onChanged: (v) async {
                if (v.trim().isEmpty &&
                    viewModel.activeSearchQuery.isNotEmpty) {
                  await _fetchResources(viewModel, page: 1, searchQuery: '');
                }
              },
            ),

            // -- Status filter chips --
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  // "All" chip
                  ChoiceChip(
                    label: Text(l10n.resFilterAll),
                    selected: _selectedStatusFilter == null,
                    onSelected: (_) async {
                      setState(() => _selectedStatusFilter = null);
                      await _fetchResources(
                        viewModel,
                        page: 1,
                        forceRefresh: true,
                      );
                    },
                  ),
                  // One chip per status, driven by the enum
                  ...ResourceStatus.values.map(
                    (status) => ChoiceChip(
                      label: Text(_localizedStatus(status, l10n)),
                      selected: _selectedStatusFilter == status,
                      onSelected: (_) async {
                        setState(() => _selectedStatusFilter = status);
                        await _fetchResources(
                          viewModel,
                          page: 1,
                          forceRefresh: true,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // -- Content: loading / error / empty / list --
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
                            onPressed: () => _fetchResources(
                              viewModel,
                              page: viewModel.currentPage,
                            ),
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.typesRetry),
                          ),
                        ],
                      ),
                    )
                  : resources.isEmpty
                  ? Center(
                      child: Text(l10n.typesEmpty, style: textTheme.bodyLarge),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: resources.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final resource = resources[index];
                        return ResourceCard(
                          resource: resource,
                          isAdmin: isAdmin,
                          onRefresh: () => _fetchResources(
                            this.context.read<ResourcesViewModel>(),
                            page: 1,
                            forceRefresh: true,
                          ),
                          onReserve: () {
  final resourceId = resource.id;
  if (resourceId == null) return;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<TeacherClubReservationViewModel>(),
      child: ReservationFormSheet(
        resource: resource,
        onSuccess: () {
          // redirige vers l’onglet reservations
          context.read<NavBarViewModel>().setIndex(2);

          Navigator.pop(context); 
        },
      ),
    ),
  );
},
                          onDelete: () =>
                              _confirmAndDelete(viewModel, resource),
                        );
                      },
                    ),
            ),

            // -- Pagination --
            PaginationBar(
              currentPage: viewModel.currentPage,
              totalPages: viewModel.totalPages,
              onPageSelected: (page) => _fetchResources(viewModel, page: page),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows a confirmation dialog and deletes the resource if confirmed.
  Future<void> _confirmAndDelete(
    ResourcesViewModel viewModel,
    ResourceModel resource,
  ) async {
    final id = resource.id;
    if (id == null || id.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.resUnableToDelete),
        ),
      );
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resDeleteTitle),
        content: Text(l10n.resDeleteConfirmMessage(resource.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.resDeleteCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.resDeleteConfirm),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    final result = await viewModel.deleteResource(id);
    if (!mounted) return;

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    if (result.blockedByReservations) {
      final l10nLocal = AppLocalizations.of(context)!;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10nLocal.resCannotBeDeleted),
          content: Text(result.message),
          actions: [
            FilledButton.tonal(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10nLocal.commonOk),
            ),
          ],
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  String _localizedStatus(ResourceStatus status, AppLocalizations l10n) {
    return switch (status) {
      ResourceStatus.available => l10n.statusAvailable,
      ResourceStatus.inUse => l10n.statusInUse,
      ResourceStatus.maintenance => l10n.statusMaintenance,
      ResourceStatus.retired => l10n.statusRetired,
    };
  }

  /// Placeholder reservation popup.
  Future<void> _showReservationPopup(
    ResourceModel resource,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resReservationTitle),
        content: Text(
          l10n.resReservationPopupMessage(resource.name),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonOk),
          ),
        ],
      ),
    );
  }
}