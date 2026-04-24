import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_model/resources_view_model.dart';
import '../../../data/models/type/resource_type_model.dart';
import '../../reservations/view_model/teacher_club_reservation_view_model.dart';
import '../../reservations/view/reservation_form_sheet.dart';
import '../../navbar/view_model/navbar_view_model.dart';

/// Displays full details of a single resource.
///
/// Shows the image, name, type, location, status, custom field values,
/// and a "Reserve" button only when status == 'available'.
class ResourceDetailView extends StatefulWidget {
  final String resourceId;

  const ResourceDetailView({super.key, required this.resourceId});

  @override
  State<ResourceDetailView> createState() => _ResourceDetailViewState();
}

class _ResourceDetailViewState extends State<ResourceDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = await ResourcesViewModel.getToken();
    if (token == null || !mounted) return;
    await context.read<ResourcesViewModel>().loadResourceDetail(
      token: token,
      resourceId: widget.resourceId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResourcesViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Error surfacing
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        viewModel.clearError();
      });
    }

    // Loading state
    if (viewModel.isLoadingDetail || viewModel.selectedResource == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final resource = viewModel.selectedResource!;
    final isAvailable = resource.status == 'available';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // ── Image + back button ──────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: colorScheme.surface,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: colorScheme.surface.withValues(alpha: 0.85),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: resource.image != null
                  ? Image.network(
                      resource.image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: colorScheme.surfaceContainerLow,
                        child: Icon(
                          Icons.image_outlined,
                          size: 60,
                          color: colorScheme.onSurface.withValues(alpha: 0.25),
                        ),
                      ),
                    )
                  : Container(
                      color: colorScheme.surfaceContainerLow,
                      child: Icon(
                        Icons.meeting_room_outlined,
                        size: 60,
                        color: colorScheme.onSurface.withValues(alpha: 0.25),
                      ),
                    ),
            ),
          ),

          // ── Content ──────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Type + Status
                Row(
                  children: [
                    if (resource.resourceType.icon != null)
                      Icon(
                        IconData(
                          resource.resourceType.icon!.codePoint,
                          fontFamily: resource.resourceType.icon!.fontFamily,
                        ),
                        size: 16,
                        color: colorScheme.primary,
                      ),
                    const SizedBox(width: 6),
                    Text(
                      resource.resourceType.name.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    _StatusBadge(status: resource.status),
                  ],
                ),
                const SizedBox(height: 10),

                // Name
                Text(
                  resource.name,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                // Location
                if (resource.location != null)
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: resource.location!,
                  ),
                const SizedBox(height: 20),

                // ── Custom fields ────────────────────────────────────────
                if (resource.customFieldValues.isNotEmpty) ...[
                  Text(
                    'Details',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...resource.resourceType.customFields.map((field) {
                    final value = resource.customFieldValues[field.fieldName];
                    if (value == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DetailTile(
                        label: field.label,
                        value: _formatValue(field.fieldType, value),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ],

                // ── Availability note ────────────────────────────────────
                if (!isAvailable)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'This resource is currently not available for booking.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),

      // ── Reserve button (only if available) ──────────────────────────────
      bottomNavigationBar: isAvailable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('Reserve this resource'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      builder: (_) => ChangeNotifierProvider.value(
                        value: context.read<TeacherClubReservationViewModel>(),
                        child: ReservationFormSheet(
                          resource: resource,
                          onSuccess: () {
                            // naviguer vers l'onglet Reservations dans NavBar
                            context.read<NavBarViewModel>().setIndex(2);
                            Navigator.pop(context); // ferme le detail view
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            )
          : null,
    );
  }

  String _formatValue(CustomFieldType fieldType, dynamic value) {
    if (fieldType == CustomFieldType.boolean) {
      return (value == true || value == 'true') ? 'Yes' : 'No';
    }
    if (fieldType == CustomFieldType.number) {
      return '$value';
    }
    if (fieldType == CustomFieldType.enumType) {
      return '$value';
    }
    return '$value';
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: colorScheme.onSurface.withValues(alpha: 0.55),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Detail tile ───────────────────────────────────────────────────────────────

class _DetailTile extends StatelessWidget {
  final String label;
  final String value;
  const _DetailTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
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
