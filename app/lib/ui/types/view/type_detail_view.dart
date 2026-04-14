import 'package:flutter/material.dart';

import '../../../data/models/type/resource_type_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/left_border_container.dart';

/// A read-only detail view for a [ResourceTypeModel].
///
/// Displays the type's name, description, icon, and all custom fields
/// in a layout that mirrors the add/edit form.
class TypeDetailView extends StatelessWidget {
  /// Route path for navigation.
  static const String routeName = '/types/detail';

  const TypeDetailView({required this.resourceType, super.key});

  /// The resource type to display.
  final ResourceTypeModel resourceType;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(resourceType.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -- Required fields section --
            Text(l10n.typeDetailInfoTitle, style: textTheme.titleSmall),

            Card(
              child: LeftBorderContainer(
                padding: const EdgeInsets.all(16),
                child: Column(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon + Name row
                    Row(
                      spacing: 12,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            IconData(
                              resourceType.icon.codePoint,
                              fontFamily: resourceType.icon.fontFamily,
                            ),
                            size: 32,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            resourceType.name,
                            style: textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),

                    // Description
                    Text('Description', style: textTheme.titleSmall),
                    Text(
                      resourceType.description.isNotEmpty
                          ? resourceType.description
                          : l10n.typeDetailNoDescription,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),

            // -- Custom fields section --
            if (resourceType.customFields.isNotEmpty) ...[
              Text(
                l10n.typeDetailCustomFieldsCount(
                  resourceType.customFields.length,
                ),
                style: textTheme.titleSmall,
              ),

              ...resourceType.customFields.map(
                (field) => _CustomFieldDetailCard(field: field),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Read-only card displaying a single [CustomFieldModel].
class _CustomFieldDetailCard extends StatelessWidget {
  const _CustomFieldDetailCard({required this.field});

  final CustomFieldModel field;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: LeftBorderContainer(
        padding: const EdgeInsets.all(16),
        child: Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: field name + required badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(field.label, style: textTheme.titleMedium),
                Chip(
                  label: Text(
                    field.required
                        ? l10n.typeDetailRequired
                        : l10n.typeDetailOptional,
                  ),
                  backgroundColor: field.required
                      ? colorScheme.errorContainer
                      : colorScheme.surfaceContainerHighest,
                  labelStyle: textTheme.labelSmall?.copyWith(
                    color: field.required ? colorScheme.onErrorContainer : null,
                  ),
                ),
              ],
            ),

            // Field type
            _DetailRow(
              label: l10n.typeDetailTypeLabel,
              value: _fieldTypeLabel(field.fieldType, l10n),
            ),

            // Enum values
            if (field.fieldType == CustomFieldType.enumType &&
                field.enumValues.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.typeDetailEnumValuesLabel,
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: field.enumValues
                        .map((v) => Chip(label: Text(v)))
                        .toList(),
                  ),
                ],
              ),

            // Default value
            if (field.defaultValue != null)
              _DetailRow(
                label: l10n.typeDetailDefaultLabel,
                value: field.defaultValue.toString(),
              ),
          ],
        ),
      ),
    );
  }

  String _fieldTypeLabel(CustomFieldType type, AppLocalizations l10n) {
    switch (type) {
      case CustomFieldType.string:
        return l10n.typeFieldTypeString;
      case CustomFieldType.number:
        return l10n.typeFieldTypeNumber;
      case CustomFieldType.boolean:
        return l10n.typeFieldTypeBoolean;
      case CustomFieldType.enumType:
        return l10n.typeFieldTypeEnum;
    }
  }
}

/// A simple label–value row for displaying field details.
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: textTheme.titleSmall),
        ),
        Expanded(
          child: Text(value, style: textTheme.bodyMedium),
        ),
      ],
    );
  }
}
