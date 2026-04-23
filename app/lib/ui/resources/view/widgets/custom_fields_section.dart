import 'package:flutter/material.dart';

import '../../../../data/models/type/resource_type_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';
import 'resource_info_section.dart' show kFormHintStyle;

/// Step 4: Dynamic custom field inputs based on the selected resource type.
class CustomFieldsSection extends StatelessWidget {
  const CustomFieldsSection({
    required this.resourceType,
    required this.textControllers,
    required this.boolValues,
    required this.enumValues,
    required this.onBoolChanged,
    required this.onEnumChanged,
    super.key,
  });

  final ResourceTypeModel? resourceType;
  final Map<String, TextEditingController> textControllers;
  final Map<String, bool> boolValues;
  final Map<String, String?> enumValues;
  final void Function(String fieldName, bool value) onBoolChanged;
  final void Function(String fieldName, String? value) onEnumChanged;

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
            spacing: 12,
            children: [
              if (resourceType == null)
                Text(
                  l10n.resCustomFieldsSelectType,
                ),
              if (resourceType != null)
                ...resourceType!.customFields.expand((field) {
                  final name = field.fieldName;
                  return [
                    Text(field.label, style: textTheme.titleSmall),
                    switch (field.fieldType) {
                      CustomFieldType.string => TextFormField(
                        controller: textControllers[name],
                        decoration: InputDecoration(
                          hint: Text(
                            field.fieldType.defaultValueHint,
                            style: kFormHintStyle,
                          ),
                        ),
                        validator: (v) {
                          if (field.required &&
                              (v == null || v.trim().isEmpty)) {
                            return l10n.resCustomFieldRequired(field.label);
                          }
                          return null;
                        },
                      ),
                      CustomFieldType.number => TextFormField(
                        controller: textControllers[name],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          hint: Text(
                            field.fieldType.defaultValueHint,
                            style: kFormHintStyle,
                          ),
                        ),
                        validator: (v) {
                          final raw = v?.trim() ?? '';
                          if (field.required && raw.isEmpty) {
                            return l10n.resCustomFieldRequired(field.label);
                          }
                          if (raw.isNotEmpty && num.tryParse(raw) == null) {
                            return l10n.resCustomFieldInvalidNumber;
                          }
                          return null;
                        },
                      ),
                      CustomFieldType.boolean => Row(
                        children: [
                          Text(
                            (boolValues[name] ?? false) ? 'True' : 'False',
                            style: textTheme.bodyMedium,
                          ),
                          const Spacer(),
                          Switch(
                            value: boolValues[name] ?? false,
                            onChanged: (v) => onBoolChanged(name, v),
                          ),
                        ],
                      ),
                      CustomFieldType.enumType =>
                        DropdownButtonFormField<String>(
                          initialValue: enumValues[name],
                          decoration: InputDecoration(
                            hint: Text(
                              l10n.resCustomFieldsChooseOne,
                              style: kFormHintStyle,
                            ),
                          ),
                          items: field.enumValues
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                          onChanged: (v) => onEnumChanged(name, v),
                          validator: (v) {
                            if (field.required &&
                                (v == null || v.trim().isEmpty)) {
                              return l10n.resCustomFieldRequired(field.label);
                            }
                            return null;
                          },
                        ),
                    },
                  ];
                }),
            ],
          ),
        ),
      ),
    );
  }
}
