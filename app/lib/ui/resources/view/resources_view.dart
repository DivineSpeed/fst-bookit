import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../data/models/type/resource_type_model.dart';
import '../view_model/resources_view_model.dart';
import 'resource_detail_view.dart';

class ResourcesView extends StatefulWidget {
  static const String routeName = '/resources';
  const ResourcesView({super.key});

  @override
  State<ResourcesView> createState() => _ResourcesViewState();
}

class _ResourcesViewState extends State<ResourcesView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final token = await ResourcesViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<ResourcesViewModel>().init(token: token);
  }

  Future<void> _refresh() async {
    final token = await ResourcesViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<ResourcesViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await ResourcesViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<ResourcesViewModel>().loadMore(token: token);
    }
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<ResourcesViewModel>(),
        child: const _FilterSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResourcesViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    final error = viewModel.errorMessage;
    if (error != null) {
      final messenger = ScaffoldMessenger.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        messenger.showSnackBar(SnackBar(content: Text(error)));
        viewModel.clearError();
      });
    }

    // Nombre de filtres actifs (badge sur le bouton filtre)
    final activeFilters = [
      viewModel.selectedTypeId != null,
      viewModel.selectedStatus != null,
      viewModel.hasDateFilter,
      viewModel.hasCapacityFilter,
    ].where((v) => v).length;

    return Column(
      children: [
        // ── Search + Filter button ───────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (q) async {
                    final token = await ResourcesViewModel.getToken();
                    if (token == null) return;
                    if (!mounted) return;
                    context
                        .read<ResourcesViewModel>()
                        .onSearchChanged(q, token: token);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search resources...',
                    prefixIcon: Icon(
                      Icons.search,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () async {
                              _searchController.clear();
                              final token =
                                  await ResourcesViewModel.getToken();
                              if (token == null || !mounted) return;
                              context
                                  .read<ResourcesViewModel>()
                                  .onSearchChanged('', token: token);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: colorScheme.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Bouton filtre avec badge
              Badge(
                isLabelVisible: activeFilters > 0,
                label: Text('$activeFilters'),
                backgroundColor: colorScheme.error,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                  ),
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: _openFilters,
                ),
              ),
            ],
          ),
        ),

        // ── Type chips ───────────────────────────────────────────────────────
        _TypeChips(viewModel: viewModel),

        // ── Active filter tags (date, capacity) ──────────────────────────────
        if (viewModel.hasDateFilter || viewModel.hasCapacityFilter)
          _ActiveFilterTags(viewModel: viewModel),

        // ── List ─────────────────────────────────────────────────────────────
        Expanded(
          child: _ResourcesList(
            viewModel: viewModel,
            scrollController: _scrollController,
            onRefresh: _refresh,
          ),
        ),
      ],
    );
  }
}

// ── Active filter tags ────────────────────────────────────────────────────────

class _ActiveFilterTags extends StatelessWidget {
  final ResourcesViewModel viewModel;
  const _ActiveFilterTags({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Wrap(
        spacing: 8,
        children: [
          if (viewModel.hasDateFilter)
            Chip(
              label: Text(
                DateFormat('dd MMM yyyy').format(viewModel.selectedDate!),
              ),
              deleteIcon: const Icon(Icons.close, size: 14),
              onDeleted: () async {
                final token = await ResourcesViewModel.getToken();
                if (token == null) return;
                viewModel.selectDate(null, token: token);
              },
              backgroundColor: colorScheme.primaryContainer,
              labelStyle:
                  TextStyle(color: colorScheme.onPrimaryContainer, fontSize: 12),
            ),
          if (viewModel.hasCapacityFilter)
            Chip(
              label: Text(
                'Capacity: ${viewModel.minCapacity.round()}–${viewModel.maxCapacity.round()}',
              ),
              deleteIcon: const Icon(Icons.close, size: 14),
              onDeleted: () async {
                final token = await ResourcesViewModel.getToken();
                if (token == null) return;
                viewModel.updateCapacityRange(
                  min: 0,
                  max: 100,
                  token: token,
                );
              },
              backgroundColor: colorScheme.secondaryContainer,
              labelStyle: TextStyle(
                color: colorScheme.onSecondaryContainer,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Type chips ────────────────────────────────────────────────────────────────

class _TypeChips extends StatelessWidget {
  final ResourcesViewModel viewModel;
  const _TypeChips({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    if (viewModel.isLoadingTypes) {
      return const SizedBox(
        height: 44,
        child: Center(child: LinearProgressIndicator()),
      );
    }
    if (viewModel.resourceTypes.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final allTypes = <ResourceTypeModel?>[null, ...viewModel.resourceTypes];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: allTypes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final type = allTypes[index];
          final isSelected = viewModel.selectedTypeId == type?.id;
          return ChoiceChip(
            avatar: type?.icon != null
    ? Icon(
        IconData(type!.icon!.codePoint, fontFamily: type.icon!.fontFamily),
        size: 16,
      )
    : null,
            label: Text(type?.name ?? 'All'),
            selected: isSelected,
            onSelected: (_) async {
              final token = await ResourcesViewModel.getToken();
              if (token == null) return;
              context
                  .read<ResourcesViewModel>()
                  .selectType(type?.id, token: token);
            },
            selectedColor: colorScheme.primaryContainer,
            labelStyle: TextStyle(
              color: isSelected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurface,
              fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          );
        },
      ),
    );
  }
}

// ── Filter bottom sheet ───────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late double _localMin;
  late double _localMax;

  @override
  void initState() {
    super.initState();
    final vm = context.read<ResourcesViewModel>();
    _localMin = vm.minCapacity;
    _localMax = vm.maxCapacity;
  }

  static const _statuses = [
    (null, 'All'),
    ('available', 'Available'),
    ('in_use', 'In Use'),
    ('maintenance', 'Maintenance'),
    ('retired', 'Retired'),
  ];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResourcesViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(
                'Filters',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  final token = await ResourcesViewModel.getToken();
                  if (token == null || !context.mounted) return;
                  setState(() {
                    _localMin = 0;
                    _localMax = 100;
                  });
                  await context
                      .read<ResourcesViewModel>()
                      .clearAllFilters(token: token);
                  if (!context.mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('Clear all'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Date picker ────────────────────────────────────────────────────
          Text('Available on', style: textTheme.labelLarge),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: viewModel.selectedDate ?? DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked == null || !context.mounted) return;
              final token = await ResourcesViewModel.getToken();
              if (token == null || !context.mounted) return;
              await context
                  .read<ResourcesViewModel>()
                  .selectDate(picked, token: token);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: viewModel.selectedDate != null
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: viewModel.selectedDate != null
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    viewModel.selectedDate != null
                        ? DateFormat('EEEE, dd MMM yyyy')
                            .format(viewModel.selectedDate!)
                        : 'Select a date',
                    style: textTheme.bodyMedium?.copyWith(
                      color: viewModel.selectedDate != null
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  if (viewModel.selectedDate != null)
                    GestureDetector(
                      onTap: () async {
                        final token = await ResourcesViewModel.getToken();
                        if (token == null || !context.mounted) return;
                        context
                            .read<ResourcesViewModel>()
                            .selectDate(null, token: token);
                      },
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Status chips ───────────────────────────────────────────────────
          Text('Status', style: textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _statuses.map((s) {
              final (value, label) = s;
              final isSelected = viewModel.selectedStatus == value;
              return ChoiceChip(
                label: Text(label),
                selected: isSelected,
                onSelected: (_) async {
                  final token = await ResourcesViewModel.getToken();
                  if (token == null || !context.mounted) return;
                  context
                      .read<ResourcesViewModel>()
                      .selectStatus(value, token: token);
                },
                selectedColor: colorScheme.primaryContainer,
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // ── Capacity range slider ──────────────────────────────────────────
          Row(
            children: [
              Text('Capacity', style: textTheme.labelLarge),
              const Spacer(),
              Text(
                '${_localMin.round()} – ${_localMax.round()} seats',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RangeSlider(
            values: RangeValues(_localMin, _localMax),
            min: 0,
            max: 100,
            divisions: 20,
            activeColor: colorScheme.primary,
            inactiveColor: colorScheme.surfaceContainerHighest,
            labels: RangeLabels(
              '${_localMin.round()}',
              '${_localMax.round()}',
            ),
            onChanged: (values) {
              setState(() {
                _localMin = values.start;
                _localMax = values.end;
              });
            },
            onChangeEnd: (values) async {
              final token = await ResourcesViewModel.getToken();
              if (token == null || !context.mounted) return;
              context.read<ResourcesViewModel>().updateCapacityRange(
                min: values.start,
                max: values.end,
                token: token,
              );
            },
          ),
          const SizedBox(height: 8),

          // ── Apply button ───────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Apply filters'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Resources list ────────────────────────────────────────────────────────────

class _ResourcesList extends StatelessWidget {
  final ResourcesViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;

  const _ResourcesList({
    required this.viewModel,
    required this.scrollController,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (viewModel.isLoadingResources) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.resources.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No resources found',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.45),
                  ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount:
            viewModel.resources.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.resources.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _ResourceCard(resource: viewModel.resources[index]),
          );
        },
      ),
    );
  }
}

// ── Resource card ─────────────────────────────────────────────────────────────

class _ResourceCard extends StatelessWidget {
  final ResourceModel resource;
  const _ResourceCard({required this.resource});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<ResourcesViewModel>(),
              child: ResourceDetailView(resourceId: resource.id),
            ),
          ),
        );
      },
      child: Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            if (resource.image != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  resource.image!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _ImagePlaceholder(),
                ),
              )
            else
              _ImagePlaceholder(),

            // Info
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          resource.resourceType.name.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      _StatusBadge(status: resource.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    resource.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (resource.location != null)
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            resource.location!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  static const _config = {
    'available': (Color(0xFF3B6D11), Color(0xFFEAF3DE), 'Available'),
    'in_use': (Color(0xFF185FA5), Color(0xFFE6F1FB), 'In Use'),
    'maintenance': (Color(0xFF854F0B), Color(0xFFFAEEDA), 'Maintenance'),
    'retired': (Color(0xFF5F5E5A), Color(0xFFF1EFE8), 'Retired'),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final label = cfg?.$3 ?? status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

// ── Image placeholder ─────────────────────────────────────────────────────────

class _ImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: Theme.of(context)
              .colorScheme
              .onSurface
              .withValues(alpha: 0.25),
        ),
      ),
    );
  }
}