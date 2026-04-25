import 'package:flutter/material.dart';

import '../../../../data/models/type/resource_type_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';
import 'custom_field_draft.dart';

/// A card widget for editing a single custom field draft.
///
/// Displays a form with fields for name, type, optional enum values,
/// and a default value. Wraps content in a [Card] with a [LeftBorderContainer].
class CustomFieldCard extends StatelessWidget {
  const CustomFieldCard({
    required this.draft,
    required this.canDelete,
    required this.onDelete,
    required this.onChanged,
    required this.onAddEnumValues,
    super.key,
  });

  /// The mutable draft holding controllers and state for this field.
  final CustomFieldDraft draft;

  /// Whether the delete button should be enabled.
  final bool canDelete;

  /// Called when the user taps the delete button.
  final VoidCallback onDelete;

  /// Called whenever any value in the draft changes, so the parent can rebuild.
  final VoidCallback onChanged;

  /// Called when the user enters comma-separated enum values that need parsing.
  final void Function(CustomFieldDraft draft, String rawValue) onAddEnumValues;

  static const _hintStyle = TextStyle(color: Colors.grey);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final isEnum = draft.selectedFieldType == CustomFieldType.enumType;

    return Card(
      child: LeftBorderContainer(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: draft.formKey,
          child: Column(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Required switch + Delete button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Text(l10n.typeFieldRequired, style: textTheme.titleSmall),
                      Switch(
                        value: draft.requiredValue,
                        onChanged: (value) {
                          draft.requiredValue = value;
                          onChanged();
                        },
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: canDelete ? onDelete : null,
                    icon: const Icon(Icons.delete_rounded),
                  ),
                ],
              ),

              // Field Name
              Text(l10n.typeFieldNameLabel, style: textTheme.titleSmall),
              TextFormField(
                controller: draft.fieldNameController,
                decoration: InputDecoration(
                  hintText: l10n.typeFieldNameHint,
                  hintStyle: _hintStyle,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.typeFieldNameRequired;
                  }
                  return null;
                },
              ),

              // Field Type
              Text(l10n.typeFieldTypeLabel, style: textTheme.titleSmall),
              DropdownButtonFormField<CustomFieldType>(
                initialValue: draft.selectedFieldType,
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: l10n.typeFieldTypeHint,
                  hintStyle: _hintStyle,
                ),
                items: CustomFieldType.values
                    .map(
                      (fieldType) => DropdownMenuItem<CustomFieldType>(
                        value: fieldType,
                        child: Text(_fieldTypeLabel(fieldType, l10n)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  draft.selectedFieldType = value;
                  if (value != CustomFieldType.enumType) {
                    draft.enumValues.clear();
                    draft.enumValuesController.clear();
                  }
                  onChanged();
                },
                validator: (value) {
                  if (value == null) return l10n.typeFieldTypeRequired;
                  return null;
                },
              ),

              // Enum Values (only when enum type is selected)
              if (isEnum) ...[
                Text(
                  l10n.typeFieldEnumValuesLabel,
                  style: textTheme.titleSmall,
                ),
                TextFormField(
                  controller: draft.enumValuesController,
                  decoration: InputDecoration(
                    hintText: l10n.typeFieldEnumValuesHint,
                    hintStyle: _hintStyle,
                  ),
                  onChanged: (value) {
                    if (value.contains(',')) onAddEnumValues(draft, value);
                  },
                  onFieldSubmitted: (value) => onAddEnumValues(draft, value),
                  validator: (_) {
                    if (!isEnum) return null;
                    if (draft.enumValues.isEmpty) {
                      return l10n.typeFieldEnumValuesRequired;
                    }
                    return null;
                  },
                ),
                if (draft.enumValues.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: draft.enumValues
                        .map(
                          (value) => Chip(
                            label: Text(value),
                            onDeleted: () {
                              draft.enumValues.remove(value);
                              if (draft.defaultValueController.text == value) {
                                draft.defaultValueController.clear();
                              }
                              onChanged();
                            },
                          ),
                        )
                        .toList(),
                  ),
              ],

              // Default Value (only when a field type is selected)
              if (draft.selectedFieldType != null) ...[
                Text(
                  l10n.typeFieldDefaultValueLabel,
                  style: textTheme.titleSmall,
                ),
                if (!isEnum)
                  TextFormField(
                    controller: draft.defaultValueController,
                    decoration: InputDecoration(
                      hintText:
                          _defaultValueHint(draft.selectedFieldType, l10n) ??
                          l10n.typeFieldDefaultValueOptionalHint,
                      hintStyle: _hintStyle,
                    ),
                    validator: (value) {
                      final fieldType = draft.selectedFieldType;
                      if (fieldType == null) {
                        return l10n.typeFieldSelectTypeFirst;
                      }
                      return _validateDefaultValue(
                        fieldType,
                        value?.trim() ?? '',
                        l10n,
                      );
                    },
                  ),
                if (isEnum)
                  DropdownButtonFormField<String>(
                    initialValue:
                        draft.enumValues.contains(
                          draft.defaultValueController.text,
                        )
                        ? draft.defaultValueController.text
                        : '',
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: l10n.typeFieldDefaultEnumHint,
                      hintStyle: _hintStyle,
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: '',
                        child: Text(l10n.typeFieldNoDefaultValue),
                      ),
                      ...draft.enumValues.map(
                        (value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      draft.defaultValueController.text = (value ?? '').trim();
                      onChanged();
                    },
                    validator: (value) {
                      final fieldType = draft.selectedFieldType;
                      if (fieldType == null) {
                        return l10n.typeFieldSelectTypeFirst;
                      }
                      return _validateDefaultValue(
                        fieldType,
                        (value ?? '').trim(),
                        l10n,
                        enumValues: draft.enumValues,
                      );
                    },
                  ),
              ],
            ],
          ),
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

  String? _defaultValueHint(CustomFieldType? type, AppLocalizations l10n) {
    if (type == null) return null;
    switch (type) {
      case CustomFieldType.string:
        return l10n.typeFieldDefaultHintString;
      case CustomFieldType.number:
        return l10n.typeFieldDefaultHintNumber;
      case CustomFieldType.boolean:
        return l10n.typeFieldDefaultHintBoolean;
      case CustomFieldType.enumType:
        return l10n.typeFieldDefaultHintEnum;
    }
  }

  String? _validateDefaultValue(
    CustomFieldType type,
    String value,
    AppLocalizations l10n, {
    List<String> enumValues = const [],
  }) {
    if (value.isEmpty) return null;

    switch (type) {
      case CustomFieldType.string:
        return null;
      case CustomFieldType.number:
        return num.tryParse(value) == null
            ? l10n.typeFieldErrorInvalidNumber
            : null;
      case CustomFieldType.boolean:
        final lower = value.toLowerCase();
        return lower == 'true' || lower == 'false'
            ? null
            : l10n.typeFieldErrorUseTrueFalse;
      case CustomFieldType.enumType:
        return enumValues.contains(value)
            ? null
            : l10n.typeFieldErrorEnumDefault;
    }
  }
}
