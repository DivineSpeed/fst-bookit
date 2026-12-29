import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/left_border_container.dart';
import '../view/edit_resource_view.dart';
import '../view/resource_detail_view.dart';

/// A card displaying a single resource with image, status tags,
/// location, and admin actions (edit/delete).
class ResourceCard extends StatelessWidget {
  const ResourceCard({
    required this.resource,
    required this.isAdmin,
    required this.onDelete,
    required this.onRefresh,
    required this.onReserve,
    super.key,
  });

  final ResourceModel resource;
  final bool isAdmin;
  final VoidCallback onDelete;
  final VoidCallback onRefresh;
  final VoidCallback onReserve;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = resource.status;
    final l10n = AppLocalizations.of(context)!;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: LeftBorderContainer(
        borderColor: status.color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            resource.image != null && resource.image!.trim().isNotEmpty
                ? Image.network(
                    resource.image!,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _imagePlaceholder(),
                  )
                : _imagePlaceholder(),

            // Content
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () =>
                  context.push(ResourceDetailView.routeName, extra: resource),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tags + admin menu
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _StatusPill(
                                text: resource.resourceType.name.toUpperCase(),
                                color: const Color(0xFF4E5D6C),
                              ),
                              _StatusPill(
                                text: _localizedStatus(
                                  status,
                                  l10n,
                                ).toUpperCase(),
                                color: status.color,
                              ),
                            ],
                          ),
                        ),
                        if (isAdmin)
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                final result = await context.push(
                                  EditResourceView.routeName,
                                  extra: resource,
                                );
                                if (result != null && context.mounted) {
                                  onRefresh();
                                }
                              } else if (value == 'delete') {
                                onDelete();
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(l10n.resCardEdit),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(l10n.resCardDelete),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Name
                    Text(
                      resource.name,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Location + reserve/lock
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 17),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            resource.location?.trim().isNotEmpty == true
                                ? resource.location!
                                : l10n.resNoLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        if (resource.status == ResourceStatus.available)
                          IconButton(
                            tooltip: l10n.resReserve,
                            onPressed: onReserve,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          )
                        else
                          Icon(
                            Icons.lock_outline,
                            color: Colors.grey.shade500,
                            size: 20,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 140,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Colors.grey),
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
}

/// A small colored pill/badge for status and type tags.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
