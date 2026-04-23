import 'package:flutter/material.dart';

import '../../../../data/models/resource/resource_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';

/// Hint style used across resource form fields.
const kFormHintStyle = TextStyle(color: Colors.grey);

/// Step 1: Resource name, location, and status.
class ResourceInfoSection extends StatelessWidget {
  const ResourceInfoSection({
    required this.nameController,
    required this.locationController,
    required this.selectedStatus,
    required this.onStatusChanged,
    super.key,
  });

  final TextEditingController nameController;
  final TextEditingController locationController;
  final ResourceStatus selectedStatus;
  final ValueChanged<ResourceStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return LeftBorderContainer(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.resInfoName, style: textTheme.titleSmall),
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  hint: Text(l10n.resInfoNameHint, style: kFormHintStyle),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.resInfoNameRequired;
                  }
                  return null;
                },
              ),
              Text(l10n.resInfoLocation, style: textTheme.titleSmall),
              TextFormField(
                controller: locationController,
                decoration: InputDecoration(
                  hint: Text(l10n.resInfoLocationHint, style: kFormHintStyle),
                ),
              ),
              Text(l10n.resInfoStatus, style: textTheme.titleSmall),
              DropdownButtonFormField<ResourceStatus>(
                initialValue: selectedStatus,
                decoration: InputDecoration(
                  hint: Text(l10n.resInfoSelectStatus, style: kFormHintStyle),
                ),
                items: [
                  DropdownMenuItem(
                    value: ResourceStatus.available,
                    child: Text(l10n.resInfoStatusAvailable),
                  ),
                  DropdownMenuItem(
                    value: ResourceStatus.inUse,
                    child: Text(l10n.resInfoStatusInUse),
                  ),
                  DropdownMenuItem(
                    value: ResourceStatus.maintenance,
                    child: Text(l10n.resInfoStatusMaintenance),
                  ),
                  DropdownMenuItem(
                    value: ResourceStatus.retired,
                    child: Text(l10n.resInfoStatusRetired),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) onStatusChanged(v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
