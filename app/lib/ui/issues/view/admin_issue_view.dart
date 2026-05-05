import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/issue/issue_model.dart';
import '../view_model/admin_issue_view_model.dart';
import 'admin_issue_detail_view.dart';

/// Admin issue management screen.
///
/// Shows ALL issue reports from all users with status/type filtering,
/// search, infinite scroll, and quick status update from the card.
class AdminIssueView extends StatefulWidget {
  const AdminIssueView({super.key});

  @override
  State<AdminIssueView> createState() => _AdminIssueViewState();
}

class _AdminIssueViewState extends State<AdminIssueView> {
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
    final token = await AdminIssueViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<AdminIssueViewModel>().loadIssues(token: token);
  }

  Future<void> _refresh() async {
    final token = await AdminIssueViewModel.getToken();
    if (token == null || !mounted) return;
    context.read<AdminIssueViewModel>().refresh(token: token);
  }

  void _onScroll() async {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = await AdminIssueViewModel.getToken();
      if (token == null || !mounted) return;
      context.read<AdminIssueViewModel>().loadMore(token: token);
    }
  }

 

  List<(IssueStatus?, String)> get _statuses => [
  (null, AppLocalizations.of(context)!.all),
  (IssueStatus.open, AppLocalizations.of(context)!.open),
  (IssueStatus.inProgress, AppLocalizations.of(context)!.inProgress),
  (IssueStatus.resolved, AppLocalizations.of(context)!.resolved),
  (IssueStatus.dismissed, AppLocalizations.of(context)!.dismissed),
];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminIssueViewModel>();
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

    return Column(
      children: [
        // ── Open issues badge ────────────────────────────────────────────
        if (viewModel.openCount > 0)
          
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAEEDA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined,
                    color: Color(0xFF854F0B), size: 18),
                const SizedBox(width: 8),
                Text(
                  '${viewModel.openCount} open issue${viewModel.openCount > 1 ? 's' : ''} awaiting review',
                  style: const TextStyle(
                    color: Color(0xFF854F0B),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

        // ── Search bar ───────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (q) async {
              final token = await AdminIssueViewModel.getToken();
              if (token == null || !mounted) return;
              if (!context.mounted) return;
              context
                  .read<AdminIssueViewModel>()
                  .onSearchChanged(q, token: token);
            },
            decoration: InputDecoration(
              hintText: l10n.searchByUserResourceOrDescription,
              prefixIcon: Icon(Icons.search,
                  color: colorScheme.onSurfaceVariant),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () async {
                        _searchController.clear();
                        final token =
                            await AdminIssueViewModel.getToken();
                        if (token == null || !mounted) return;
                        if (!context.mounted) return;
                        context
                            .read<AdminIssueViewModel>()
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

        // ── Status filter chips ──────────────────────────────────────────
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _statuses.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (value, label) = _statuses[index];
              

              final isSelected = viewModel.selectedStatus == value;

              return FilterChip(
                label: Text(label),
                selected: isSelected,
                onSelected: (_) async {
                  final token = await AdminIssueViewModel.getToken();
                  if (token == null || !mounted) return;
                  context.read<AdminIssueViewModel>().selectStatus(value, token: token);
                },
                selectedColor: colorScheme.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              );
            },
          ),
        ),

        // ── List ─────────────────────────────────────────────────────────
        Expanded(
          child: _AdminIssueList(
            viewModel: viewModel,
            scrollController: _scrollController,
            onRefresh: _refresh,
          ),
        ),
      ],
    );
  }
}

// ── List ──────────────────────────────────────────────────────────────────────

class _AdminIssueList extends StatelessWidget {
  final AdminIssueViewModel viewModel;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;
  

  const _AdminIssueList({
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

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount:
            viewModel.issues.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == viewModel.issues.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _AdminIssueCard(issue: viewModel.issues[index]),
          );
        },
      ),
    );
  }
}

// ── Admin issue card ──────────────────────────────────────────────────────────

class _AdminIssueCard extends StatelessWidget {
  final IssueModel issue;

  const _AdminIssueCard({required this.issue});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isOpen = issue.status == IssueStatus.open;
    final l10n = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<AdminIssueViewModel>(),
              child: AdminIssueDetailView(issueId: issue.id),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOpen
                ? const Color(0xFF854F0B).withValues(alpha: 0.4)
                : colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: isOpen ? 1.5 : 1,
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

              // ── Reporter ──────────────────────────────────────────────
              if (issue.reportedBy != null)
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 13,
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(width: 4),
                    Text(
                      '${issue.reportedBy!.name} · ${issue.reportedBy!.role}',
                      style: textTheme.bodySmall?.copyWith(
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 4),

              // ── Type + date ───────────────────────────────────────────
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
                  if (issue.createdAt != null) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.calendar_today_outlined,
                        size: 13,
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('EEE dd MMM yyyy')
                          .format(issue.createdAt!.toLocal()),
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

              // ── Quick action (open only) ──────────────────────────────
              if (isOpen) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.block_rounded, size: 16),
                        label: Text(l10n.dismiss),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          side:
                              BorderSide(color: colorScheme.error),
                          padding:
                              const EdgeInsets.symmetric(vertical: 8),
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                        onPressed: () =>
                            _quickStatus(context, IssueStatus.dismissed),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.build_outlined, size: 16),
                        label: const Text('In Progress'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF185FA5),
                          padding:
                              const EdgeInsets.symmetric(vertical: 8),
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                        onPressed: () =>
                            _quickStatus(context, IssueStatus.inProgress),
                      ),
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

  Future<void> _quickStatus(
      BuildContext context, IssueStatus status) async {
    final token = await AdminIssueViewModel.getToken();
    if (token == null || !context.mounted) return;
    context.read<AdminIssueViewModel>().updateStatus(
          token: token,
          id: issue.id,
          status: status,
        );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _IssueStatusBadge extends StatelessWidget {
  final IssueStatus status;
  const _IssueStatusBadge({required this.status});

  // Configuration avec clés simples (static const est obligatoire ici)
  static const _config = {
    IssueStatus.open: (Color(0xFF854F0B), Color(0xFFFAEEDA), 'open'),
    IssueStatus.inProgress: (Color(0xFF185FA5), Color(0xFFE6F1FB), 'inProgress'),
    IssueStatus.resolved: (Color(0xFF3B6D11), Color(0xFFEAF3DE), 'resolved'),
    IssueStatus.dismissed: (Color(0xFF5F5E5A), Color(0xFFF1EFE8), 'dismissed'),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final key = cfg?.$3 ?? 'open';

    // Traduction selon la clé
    final label = switch (key) {
      'open' => l10n.open,
      'inProgress' => l10n.inProgress,
      'resolved' => l10n.resolved,
      'dismissed' => l10n.dismissed,
      _ => key,
    };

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