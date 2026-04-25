import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/issue/issue_model.dart';
import '../view_model/teacher_club_issue_view_model.dart';

/// Full detail screen for a single issue report (teacher/club view).
///
/// Read-only: shows all fields, status banner, and photo gallery.
class IssueDetailView extends StatefulWidget {
  final String issueId;

  const IssueDetailView({super.key, required this.issueId});

  @override
  State<IssueDetailView> createState() => _IssueDetailViewState();
}

class _IssueDetailViewState extends State<IssueDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = await TeacherClubIssueViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<TeacherClubIssueViewModel>().loadDetail(
          token: token,
          id: widget.issueId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeacherClubIssueViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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

    if (viewModel.isLoadingDetail || viewModel.selectedIssue == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Issue Report')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final issue = viewModel.selectedIssue!;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: const Text('Issue Report'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Status banner ──────────────────────────────────────────
            _IssueStatusBanner(status: issue.status),
            const SizedBox(height: 20),

            // ── Resource ───────────────────────────────────────────────
            if (issue.resource != null) ...[
              _SectionTitle('Resource'),
              _InfoTile(
                icon: Icons.meeting_room_outlined,
                label: 'Name',
                value: issue.resource!.name,
              ),
              if (issue.resource!.location != null)
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: issue.resource!.location!,
                ),
              const SizedBox(height: 16),
            ],

            // ── Issue details ──────────────────────────────────────────
            _SectionTitle('Issue Details'),
            _InfoTile(
              icon: _issueTypeIcon(issue.type),
              label: 'Type',
              value: issue.type.label,
            ),
            _InfoTile(
              icon: Icons.description_outlined,
              label: 'Description',
              value: issue.description,
            ),
            const SizedBox(height: 16),

            // ── Photos ─────────────────────────────────────────────────
            if (issue.images.isNotEmpty) ...[
              _SectionTitle('Attached Photos'),
              const SizedBox(height: 4),
              _PhotoGallery(urls: issue.images),
              const SizedBox(height: 16),
            ],

            // ── Submitted ──────────────────────────────────────────────
            if (issue.createdAt != null)
              Text(
                'Submitted on ${DateFormat('dd MMM yyyy, HH:mm').format(issue.createdAt!.toLocal())}',
                style: textTheme.bodySmall?.copyWith(
                  color:
                      colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Status banner ─────────────────────────────────────────────────────────────

class _IssueStatusBanner extends StatelessWidget {
  final IssueStatus status;
  const _IssueStatusBanner({required this.status});

  static const _config = {
    IssueStatus.open: (
      Color(0xFF854F0B),
      Color(0xFFFAEEDA),
      Icons.flag_outlined,
      'Open',
      'Your report is awaiting review.'
    ),
    IssueStatus.inProgress: (
      Color(0xFF185FA5),
      Color(0xFFE6F1FB),
      Icons.build_outlined,
      'In Progress 🔧',
      'Our team is working on this.'
    ),
    IssueStatus.resolved: (
      Color(0xFF3B6D11),
      Color(0xFFEAF3DE),
      Icons.check_circle_outline_rounded,
      'Resolved ✅',
      'This issue has been resolved.'
    ),
    IssueStatus.dismissed: (
      Color(0xFF5F5E5A),
      Color(0xFFF1EFE8),
      Icons.block_rounded,
      'Dismissed',
      'This report was dismissed.'
    ),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _config[status];
    final textColor = cfg?.$1 ?? Colors.grey.shade700;
    final bgColor = cfg?.$2 ?? Colors.grey.shade100;
    final icon = cfg?.$3 ?? Icons.info_outline;
    final title = cfg?.$4 ?? status.label;
    final subtitle = cfg?.$5 ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textColor.withValues(alpha: 0.8),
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
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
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

// ── Shared helpers ────────────────────────────────────────────────────────────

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