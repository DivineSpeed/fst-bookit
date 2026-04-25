import 'package:flutter/material.dart';

import '../../../../config/icon_options.dart';
import '../../../../data/models/type/resource_type_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';
import 'custom_field_draft.dart';
import 'custom_field_card.dart';
import 'icon_picker.dart';

/// Reusable form widget for creating or editing a resource type.
class ResourceTypeForm extends StatefulWidget {
  const ResourceTypeForm({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    required this.onCancel,
    super.key,
    this.initialType,
    this.isLoading = false,
  });

  /// App bar title for the screen containing this form.
  final String title;

  /// Label for the primary submit button.
  final String submitLabel;

  /// Initial values used to prefill form in edit mode.
  final ResourceTypeModel? initialType;

  /// Whether the form submit action is currently in progress.
  final bool isLoading;

  /// Invoked with a built [ResourceTypeModel] after local validation succeeds.
  final Future<void> Function(ResourceTypeModel resourceType) onSubmit;

  /// Invoked when user taps cancel.
  final VoidCallback onCancel;

  @override
  State<ResourceTypeForm> createState() => _ResourceTypeFormState();
}

class _ResourceTypeFormState extends State<ResourceTypeForm> {
  static const double _iconItemExtent = 62; // 52 width + 10 separator

  int _selectedIconIndex = 0;
  final ScrollController _iconsScrollController = ScrollController();
  final GlobalKey<FormState> _requiredFieldsFormKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<CustomFieldDraft> _customFields = [CustomFieldDraft()];

  bool get _isEditing => widget.initialType != null;

  @override
  void initState() {
    super.initState();
    _prefillFromInitialType();
  }

  @override
  void didUpdateWidget(covariant ResourceTypeForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Rehydrate form when parent passes a different resource type instance.
    // Using identity instead of id avoids stale state when editing the same
    // type multiple times in a row.
    if (!identical(oldWidget.initialType, widget.initialType)) {
      _prefillFromInitialType();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _iconsScrollController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    for (final customField in _customFields) {
      customField.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(widget.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.typeFormStep1, style: textTheme.titleSmall),
            Text(l10n.typeFormRequiredBuilder, style: textTheme.titleMedium),
            Card(
              child: LeftBorderContainer(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _requiredFieldsFormKey,
                  child: Column(
                    spacing: 8,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.typeFormNameLabel, style: textTheme.titleSmall),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hint: Text(
                            l10n.typeFormNameHint,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.typeFormNameRequired;
                          }
                          return null;
                        },
                      ),
                      Text(
                        l10n.typeFormDescriptionLabel,
                        style: textTheme.titleSmall,
                      ),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hint: Text(
                            l10n.typeFormDescriptionHint,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                      IconPicker(
                        selectedIndex: _selectedIconIndex,
                        onSelected: (index) {
                          setState(() => _selectedIconIndex = index);
                        },
                        controller: _iconsScrollController,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Text(l10n.typeFormStep2, style: textTheme.titleSmall),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.typeFormCustomBuilder,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _addCustomFieldCard,
                  label: Text(l10n.typeFormAddField),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            ..._customFields.asMap().entries.map((entry) {
              final index = entry.key;
              final draft = entry.value;
              return CustomFieldCard(
                key: ValueKey(draft),
                draft: draft,
                canDelete: _customFields.length > 1,
                onDelete: () {
                  setState(() {
                    _customFields.removeAt(index).dispose();
                  });
                },
                onChanged: () => setState(() {}),
                onAddEnumValues: _addEnumValues,
              );
            }),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: widget.isLoading ? null : _submit,
                icon: widget.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_isEditing ? Icons.edit : Icons.save),
                label: Text(
                  widget.submitLabel,
                  style: textTheme.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: widget.isLoading ? null : widget.onCancel,
                icon: const Icon(Icons.cancel),
                label: Text(
                  l10n.typeFormCancel,
                  style: textTheme.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Prefills local controllers/state from [widget.initialType] when present.
  void _prefillFromInitialType() {
    final initial = widget.initialType;
    if (initial == null) {
      return;
    }

    _nameController.text = initial.name;
    _descriptionController.text = initial.description;
    _selectedIconIndex = _findIconIndex(initial.icon);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToSelectedIcon();
    });

    for (final draft in _customFields) {
      draft.dispose();
    }
    _customFields
      ..clear()
      ..addAll(
        initial.customFields.isEmpty
            ? [CustomFieldDraft()]
            : initial.customFields.map(_draftFromModel),
      );
  }

  /// Scrolls the icon list so the selected icon is visible to the user.
  void _scrollToSelectedIcon() {
    if (!_iconsScrollController.hasClients) {
      return;
    }

    final targetOffset = _selectedIconIndex * _iconItemExtent;
    final maxOffset = _iconsScrollController.position.maxScrollExtent;
    final safeOffset = targetOffset.clamp(0.0, maxOffset);

    _iconsScrollController.animateTo(
      safeOffset,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /// Finds matching icon index for serialized icon metadata.
  int _findIconIndex(ResourceTypeIconDataModel icon) {
    // Prefer exact match, then fall back to codePoint-only match because
    // backend/icon serialization may normalize fontFamily values differently.
    final exactMatchIndex = IconOptions.materialIcons.indexWhere(
      (candidate) =>
          candidate.codePoint == icon.codePoint &&
          candidate.fontFamily == icon.fontFamily,
    );
    if (exactMatchIndex >= 0) {
      return exactMatchIndex;
    }

    final codePointMatchIndex = IconOptions.materialIcons.indexWhere(
      (candidate) => candidate.codePoint == icon.codePoint,
    );
    return codePointMatchIndex >= 0 ? codePointMatchIndex : 0;
  }

  /// Converts a persisted [CustomFieldModel] into a mutable [CustomFieldDraft].
  CustomFieldDraft _draftFromModel(CustomFieldModel field) {
    final draft = CustomFieldDraft();
    draft.fieldNameController.text = field.fieldName;
    draft.requiredValue = field.required;
    draft.selectedFieldType = field.fieldType;
    draft.enumValues.addAll(field.enumValues);
    draft.defaultValueController.text = field.defaultValue?.toString() ?? '';
    return draft;
  }

  /// Parses comma-separated enum input and appends unique values.
  void _addEnumValues(CustomFieldDraft draft, String rawValue) {
    final values = rawValue
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty);

    setState(() {
      for (final value in values) {
        if (!draft.enumValues.contains(value)) {
          draft.enumValues.add(value);
        }
      }
      draft.enumValuesController.clear();
    });
  }

  /// Adds a new empty custom field card.
  void _addCustomFieldCard() {
    setState(() {
      _customFields.add(CustomFieldDraft());
    });
  }

  /// Validates both sections and emits a built [ResourceTypeModel].
  Future<void> _submit() async {
    for (final draft in _customFields) {
      final pending = draft.enumValuesController.text.trim();
      if (pending.isNotEmpty) {
        _addEnumValues(draft, pending);
      }
    }

    final isRequiredFormValid =
        _requiredFieldsFormKey.currentState?.validate() ?? false;
    final allCustomFieldsValid = _customFields.every(
      (draft) => draft.formKey.currentState?.validate() ?? false,
    );

    if (!isRequiredFormValid || !allCustomFieldsValid) return;

    final selectedIcon = IconOptions.materialIcons[_selectedIconIndex];

    final resourceType = ResourceTypeModel(
      id: widget.initialType?.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      icon: ResourceTypeIconDataModel(
        codePoint: selectedIcon.codePoint,
        fontFamily: selectedIcon.fontFamily ?? 'MaterialIcons',
      ),
      customFields: _customFields.map((draft) {
        final fieldName = draft.fieldNameController.text.trim();
        final fieldType = draft.selectedFieldType!;

        return CustomFieldModel(
          fieldName: fieldName,
          label: fieldName,
          fieldType: fieldType,
          required: draft.requiredValue,
          enumValues: fieldType == CustomFieldType.enumType
              ? List<String>.from(draft.enumValues)
              : const [],
          defaultValue: fieldType.parseDefaultValue(
            draft.defaultValueController.text.trim(),
          ),
        );
      }).toList(),
    );

    await widget.onSubmit(resourceType);
  }
}
