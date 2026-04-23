import 'package:flutter/material.dart';

import '../../../../data/models/type/resource_type_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';
import 'resource_info_section.dart' show kFormHintStyle;

/// Step 3: Resource type dropdown.
class ResourceTypeSection extends StatelessWidget {
  const ResourceTypeSection({
    required this.selectedType,
    required this.resourceTypes,
    required this.onChanged,
    super.key,
  });

  final ResourceTypeModel? selectedType;
  final List<ResourceTypeModel> resourceTypes;
  final ValueChanged<ResourceTypeModel?> onChanged;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Text(l10n.resTypeLabel, style: textTheme.titleSmall),
              DropdownButtonFormField<ResourceTypeModel>(
                initialValue: selectedType,
                decoration: InputDecoration(
                  hint: selectedType != null
                      ? Text(
                          l10n.resTypeHint,
                          style: kFormHintStyle,
                        )
                      : Padding(
                          padding: EdgeInsetsGeometry.only(bottom: 16),
                          child: Text(
                            l10n.resTypeHint,
                            style: kFormHintStyle,
                          ),
                        ),
                ),
                isExpanded: true,
                items: resourceTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.name)))
                    .toList(),
                onChanged: onChanged,
                validator: (v) => v == null ? l10n.resTypeRequired : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
