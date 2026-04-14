import 'package:flutter/material.dart';

import '../../../../data/models/type/resource_type_model.dart';

/// Mutable draft state for a custom field being built in the form.
class CustomFieldDraft {
  CustomFieldDraft()
    : fieldNameController = TextEditingController(),
      defaultValueController = TextEditingController(),
      enumValuesController = TextEditingController();

  /// Per-card form key used for validating this custom field section.
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  /// Controller for custom field key/name input.
  final TextEditingController fieldNameController;

  /// Controller for default value input.
  final TextEditingController defaultValueController;

  /// Controller for raw enum input text.
  final TextEditingController enumValuesController;

  /// Parsed enum options for enum field type.
  final List<String> enumValues = [];

  /// Whether this custom field is required.
  bool requiredValue = true;

  /// Currently selected custom field type.
  CustomFieldType? selectedFieldType;

  /// Disposes all draft-owned text controllers.
  void dispose() {
    fieldNameController.dispose();
    defaultValueController.dispose();
    enumValuesController.dispose();
  }
}
