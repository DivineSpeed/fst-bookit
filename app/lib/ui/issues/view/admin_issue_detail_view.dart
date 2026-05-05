import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/issue/issue_model.dart';
import '../view_model/admin_issue_view_model.dart';

/// Full detail screen for a single issue report — admin version.
///
/// Shows complete info and allows changing status or deleting the report.
class AdminIssueDetailView extends StatefulWidget {
  final String issueId;

  const AdminIssueDetailView({super.key, required this.issueId});

  @override
  State<AdminIssueDetailView> createState() => _AdminIssueDetailViewState();
}

class _AdminIssueDetailViewState extends State<AdminIssueDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = await AdminIssueViewModel.getToken();
    if (token == null || !mounted) return;
    await context
        .read<AdminIssueViewModel>()
        .loadDetail(token: token, id: widget.issueId);
  }

  Future<void> _changeStatus(IssueStatus newStatus) async {
    final token = await AdminIssueViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<AdminIssueViewModel>().updateStatus(
          token: token,
          id: widget.issueId,
          status: newStatus,
        );
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteReport),
        content: Text(
            l10n.confirmDeleteReport),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final token = await AdminIssueViewModel.getToken();
    if (token == null || !mounted) return;

    final success = await context.read<AdminIssueViewModel>().deleteIssue(
          token: token,
          id: widget.issueId,
        );

    if (success && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminIssueViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(error), backgroundColor: colorScheme.error),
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

    if (viewModel.isLoadingDetail || viewModel.selectedIssue == null) {
      return Scaffold(
        appBar: AppBar(title:  Text(l10n.issueReport)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final issue = viewModel.selectedIssue!;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title:  Text(l10n.issueDetails),
        centerTitle: true,
        actions: [
          // Delete button.
          IconButton(
            icon: viewModel.isActioning
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.error,
                    ),
                  )
                : Icon(Icons.delete_outline_rounded, color: colorScheme.error),
            onPressed: viewModel.isActioning ? null : _delete,
            tooltip: l10n.deleteReport,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Status banner ──────────────────────────────────────────
            _StatusBanner(status: issue.status),
            const SizedBox(height: 20),

            // ── Requester info ─────────────────────────────────────────
            if (issue.reportedBy != null) ...[
              _SectionTitle(l10n.reportedBy),
              _InfoTile(
                icon: Icons.person_outline_rounded,
                label: l10n.name,
                value: issue.reportedBy!.name.isEmpty
                    ? l10n.unknown
                    : issue.reportedBy!.name,
              ),
              _InfoTile(
                icon: Icons.email_outlined,
                label: l10n.email,
                value: issue.reportedBy!.email.isEmpty
                    ? l10n.unknown
                    : issue.reportedBy!.email,
              ),
              _InfoTile(
                icon: Icons.badge_outlined,
                label: l10n.role,
                value: issue.reportedBy!.role.isEmpty
                    ? l10n.unknown
                    : issue.reportedBy!.role,
              ),
              const SizedBox(height: 16),
            ],

            // ── Resource ───────────────────────────────────────────────
            if (issue.resource != null) ...[
              _SectionTitle(l10n.resource),
              _InfoTile(
                icon: Icons.meeting_room_outlined,
                label: l10n.name,
                value: issue.resource!.name,
              ),
              if (issue.resource!.location != null)
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: l10n.location,
                  value: issue.resource!.location!,
                ),
              const SizedBox(height: 16),
            ],

            // ── Issue details ──────────────────────────────────────────
            _SectionTitle(l10n.issueDetailsSection),
            _InfoTile(
              icon: _issueTypeIcon(issue.type),
              label: l10n.type,
              value: issue.type.label,
            ),
            _InfoTile(
              icon: Icons.description_outlined,
              label: l10n.description,
              value: issue.description,
            ),
            const SizedBox(height: 16),

            // ── Photos ─────────────────────────────────────────────────
            if (issue.images.isNotEmpty) ...[
              _SectionTitle(l10n.photos),
              const SizedBox(height: 4),
              _PhotoGallery(urls: issue.images),
              const SizedBox(height: 16),
            ],

            // ── Change status ──────────────────────────────────────────
            _SectionTitle(l10n.updateStatus),
            const SizedBox(height: 4),
            _StatusSelector(
              current: issue.status,
              isActioning: viewModel.isActioning,
              onSelect: _changeStatus,
            ),
            const SizedBox(height: 16),

            // ── Submitted ──────────────────────────────────────────────
            if (issue.createdAt != null)
              Text(
               l10n.submittedOn(
  DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
      .add_Hm()
      .format(issue.createdAt!.toLocal()),
),
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
class _StatusSelector extends StatelessWidget {
  final IssueStatus current;
  final bool isActioning;
  final void Function(IssueStatus) onSelect;

  const _StatusSelector({
    required this.current,
    required this.isActioning,
    required this.onSelect,
  });

  static const _transitions = {
    IssueStatus.open: [IssueStatus.inProgress, IssueStatus.dismissed],
    IssueStatus.inProgress: [IssueStatus.resolved, IssueStatus.dismissed],
    IssueStatus.resolved: <IssueStatus>[],
    IssueStatus.dismissed: <IssueStatus>[],
  };

  
  static const _config = {
    IssueStatus.inProgress: (
      Color(0xFF185FA5),
      Color(0xFFE6F1FB),
      Icons.build_outlined,
      'markInProgress'
    ),
    IssueStatus.resolved: (
      Color(0xFF3B6D11),
      Color(0xFFEAF3DE),
      Icons.check_circle_outline_rounded,
      'markResolved'
    ),
    IssueStatus.dismissed: (
      Color(0xFF5F5E5A),
      Color(0xFFF1EFE8),
      Icons.block_rounded,
      'dismiss'
    ),
  };

  @override
  Widget build(BuildContext context) {
    final next = _transitions[current] ?? [];
    final l10n = AppLocalizations.of(context)!;

    if (next.isEmpty) {
      return Text(
        l10n.noStatusTransitions,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5),
            ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: next.map((s) {
        final cfg = _config[s];
        if (cfg == null) return const SizedBox.shrink();

        final textColor = cfg.$1;
        final bgColor = cfg.$2;
        final icon = cfg.$3;
        final key = cfg.$4;

       
        final label = switch (key) {
          'markInProgress' => l10n.markInProgress,
          'markResolved' => l10n.markResolved,
          'dismiss' => l10n.dismiss,
          _ => key,
        };

        return FilledButton.icon(
          icon: isActioning
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: textColor),
                )
              : Icon(icon, size: 16),
          label: Text(label),
          style: FilledButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: textColor,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            textStyle: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600),
          ),
          onPressed: isActioning ? null : () => onSelect(s),
        );
      }).toList(),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IssueStatus status;
  const _StatusBanner({required this.status});

 
  static const _config = {
    IssueStatus.open: (
      Color(0xFF854F0B),
      Color(0xFFFAEEDA),
      Icons.flag_outlined,
      'open'
    ),
    IssueStatus.inProgress: (
      Color(0xFF185FA5),
      Color(0xFFE6F1FB),
      Icons.build_outlined,
      'inProgress'
    ),
    IssueStatus.resolved: (
      Color(0xFF3B6D11),
      Color(0xFFEAF3DE),
      Icons.check_circle_outline_rounded,
      'resolved'
    ),
    IssueStatus.dismissed: (
      Color(0xFF5F5E5A),
      Color(0xFFF1EFE8),
      Icons.block_rounded,
      'dismissed'
    ),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final icon = cfg?.$3 ?? Icons.info_outline;
    final key = cfg?.$4 ?? 'open';

    
    final title = switch (key) {
      'open' => l10n.statusOpen,
      'inProgress' => l10n.statusInProgress,
      'resolved' => l10n.statusResolved,
      'dismissed' => l10n.statusDismissed,
      _ => key,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}

// ── Photo gallery ─────────────────────────────────────────────────────────────

class _PhotoGallery extends StatelessWidget {
  final List<String> urls;
  const _PhotoGallery({required this.urls});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => _openPhoto(context, urls[index]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                urls[index],
                width: 120,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 120,
                  height: 120,
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerLow,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openPhoto(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 16,
              color: colorScheme.onSurface.withValues(alpha: 0.45)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color:
                            colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                ),
                Text(value,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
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