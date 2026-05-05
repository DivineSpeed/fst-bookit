import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/issue/issue_model.dart';
import '../view_model/teacher_club_issue_view_model.dart';
import 'issue_detail_view.dart';
import 'issue_form_sheet.dart';

/// Issues screen for teachers and clubs.
///
/// Lists the authenticated user's own issue reports with status filtering,
/// search, and infinite scroll. A FAB opens the issue creation form.
class TeacherClubIssueView extends StatefulWidget {
  const TeacherClubIssueView({super.key});

  @override
  State<TeacherClubIssueView> createState() => _TeacherClubIssueViewState();
}

class _TeacherClubIssueViewState extends State<TeacherClubIssueView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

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
    final token = await TeacherClubIssueViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<TeacherClubIssueViewModel>().loadIssues(token: token);
  }

  Future<void> _refresh() async {
    final token = await TeacherClubIssueViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<TeacherClubIssueViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await TeacherClubIssueViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<TeacherClubIssueViewModel>().loadMore(token: token);
    }
  }

  void _openForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<TeacherClubIssueViewModel>(),
        child: IssueFormSheet(
          onSuccess: _refresh,
        ),
      ),
    );
  }
  

  static const _statuses = [
  (null, 'all'),
  (IssueStatus.open, 'open'),
  (IssueStatus.inProgress, 'inProgress'),
  (IssueStatus.resolved, 'resolved'),
  (IssueStatus.dismissed, 'dismissed'),
];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeacherClubIssueViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    // Surface errors.
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearError();
      });
    }

    // Surface success.
    final success = viewModel.successMessage;
    if (success != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 8),
                Text(success),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearSuccess();
      });
    }

    return Stack(
     
      children: [
        Column(
          children: [
            // ── Search bar ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (q) async {
                  final token =
                      await TeacherClubIssueViewModel.getToken();
                  if (token == null || !mounted) return;
                  context
                      .read<TeacherClubIssueViewModel>()
                      .onSearchChanged(q, token: token);
                },
                decoration: InputDecoration(
                  hintText: l10n.searchByResourceOrDescription,
                  prefixIcon: Icon(Icons.search,
                      color: colorScheme.onSurfaceVariant),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () async {
                            _searchController.clear();
                            final token =
                                await TeacherClubIssueViewModel.getToken();
                            if (token == null || !mounted) return;
                            context
                                .read<TeacherClubIssueViewModel>()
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

            // ── Status chips ─────────────────────────────────────────────
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _statuses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
  final (value, key) = _statuses[index];
  final l10n = AppLocalizations.of(context)!;

  final label = switch (key) {
    'all' => l10n.filterAll,
    'open' => l10n.open,
    'inProgress' => l10n.inProgress,
    'resolved' => l10n.resolved,
    'dismissed' => l10n.dismissed,
    _ => key,
  };

  final isSelected = viewModel.selectedStatus == value;

  return FilterChip(
    label: Text(label),
    selected: isSelected,
    onSelected: (_) async {
      final token = await TeacherClubIssueViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<TeacherClubIssueViewModel>().selectStatus(value, token: token);
    },
    selectedColor: colorScheme.primaryContainer,
    labelStyle: TextStyle(
      color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
    ),
  );
},
              ),
            ),

            // ── List ─────────────────────────────────────────────────────
            Expanded(
              child: _IssueList(
                viewModel: viewModel,
                scrollController: _scrollController,
                onRefresh: _refresh,
              ),
            ),
          ],
        ),

        // ── FAB ───────────────────────────────────────────────────────────
        Positioned(
          bottom: 20,
          right: 20,
          child: FloatingActionButton.extended(
            onPressed: _openForm,
            icon: const Icon(Icons.add_circle_outline),
            label: Text(l10n.reportAnIssue),
          ),
        ),
      ],
    );
  }
}

// ── List widget ───────────────────────────────────────────────────────────────

class _IssueList extends StatelessWidget {
  final TeacherClubIssueViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;

  const _IssueList({
    required this.viewModel,
    required this.scrollController,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (viewModel.isLoadingList) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.issues.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.report_off_outlined,
              size: 48,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.noIssueReportsFound,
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

    final justCreatedId = viewModel.justCreated?.id;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        itemCount:
            viewModel.issues.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.issues.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final issue = viewModel.issues[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _IssueCard(
              issue: issue,
              isHighlighted: issue.id == justCreatedId,
            ),
          );
        },
      ),
    );
  }
}

// ── Issue card ────────────────────────────────────────────────────────────────

class _IssueCard extends StatelessWidget {
  final IssueModel issue;
  final bool isHighlighted;

  const _IssueCard({required this.issue, this.isHighlighted = false});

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
              value: context.read<TeacherClubIssueViewModel>(),
              child: IssueDetailView(issueId: issue.id),
            ),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: isHighlighted
              ? colorScheme.primaryContainer.withValues(alpha: 0.35)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted
                ? colorScheme.primary.withValues(alpha: 0.5)
                : colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: isHighlighted ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Resource + status ─────────────────────────────────────
              Row(
                children: [
                  if (isHighlighted) ...[
                    Icon(Icons.fiber_new_rounded,
                        size: 18, color: colorScheme.primary),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      issue.resource?.name ?? 'Unknown resource',
                      style: textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _IssueStatusBadge(status: issue.status),
                ],
              ),
              const SizedBox(height: 6),

              // ── Type ──────────────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    _issueTypeIcon(issue.type),
                    size: 13,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    issue.type.label,
                    style: textTheme.bodySmall?.copyWith(
                      color:
                          colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  if (issue.images.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.photo_library_outlined,
                        size: 13,
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(width: 4),
                    Text(
                      '${issue.images.length}',
                      style: textTheme.bodySmall?.copyWith(
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),

              // ── Description snippet ───────────────────────────────────
              Text(
                issue.description,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              // ── Date ──────────────────────────────────────────────────
              if (issue.createdAt != null) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('EEE dd MMM yyyy')
                          .format(issue.createdAt!.toLocal()),
                      style: textTheme.bodySmall?.copyWith(
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color:
                          colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _IssueStatusBadge extends StatelessWidget {
  final IssueStatus status;
  const _IssueStatusBadge({required this.status});

  Map<IssueStatus, (Color, Color, String)> _config(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;

  return {
    IssueStatus.open: (
      const Color(0xFF854F0B),
      const Color(0xFFFAEEDA),
      l10n.issueOpen
    ),
    IssueStatus.inProgress: (
      const Color(0xFF185FA5),
      const Color(0xFFE6F1FB),
      l10n.issueInProgress
    ),
    IssueStatus.resolved: (
      const Color(0xFF3B6D11),
      const Color(0xFFEAF3DE),
      l10n.issueResolved
    ),
    IssueStatus.dismissed: (
      const Color(0xFF5F5E5A),
      const Color(0xFFF1EFE8),
      l10n.issueDismissed
    ),
  };
}

  @override
  Widget build(BuildContext context) {
    final cfg = _config(context)[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final label = cfg?.$3 ?? status.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

IconData _issueTypeIcon(IssueType type) {
  switch (type) {
    case IssueType.damage:
      return Icons.broken_image_outlined;
    case IssueType.malfunction:
      return Icons.build_outlined;
    case IssueType.conflict:
      return Icons.people_alt_outlined;
    case IssueType.other:
      return Icons.more_horiz_rounded;
  }
}