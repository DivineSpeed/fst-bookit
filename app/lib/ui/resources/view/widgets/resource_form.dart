import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/resource/resource_model.dart';
import '../../../../data/models/type/resource_type_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';
import '../../../types/view_model/types_view_model.dart';
import '../../models/session_slot.dart';
import 'custom_fields_section.dart';
import 'resource_image_section.dart';
import 'resource_info_section.dart';
import 'resource_type_section.dart';

/// Payload emitted by [ResourceForm] when the user submits.
class ResourceFormPayload {
  const ResourceFormPayload({
    required this.name,
    required this.resourceTypeId,
    required this.status,
    required this.customFieldValues,
    this.location,
    this.imagePath,
    this.blockedPeriods,
    this.weeklySchedule,
  });

  final String name;
  final String resourceTypeId;
  final ResourceStatus status;
  final Map<String, dynamic> customFieldValues;
  final String? location;
  final String? imagePath;
  final List<Map<String, dynamic>>? blockedPeriods;
  final Map<String, dynamic>? weeklySchedule;
}

/// Reusable form widget for creating or editing a resource.
///
/// Owns all form state internally. Pass [initialResource] to prefill for edit.
/// Calls [onSubmit] with a [ResourceFormPayload] after local validation.
class ResourceForm extends StatefulWidget {
  const ResourceForm({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    required this.onCancel,
    this.initialResource,
    this.isLoading = false,
    super.key,
  });

  /// App bar title.
  final String title;

  /// Label for the primary submit button.
  final String submitLabel;

  /// Initial resource to prefill the form (edit mode).
  final ResourceModel? initialResource;

  /// Whether the submit action is in progress.
  final bool isLoading;

  /// Called with a validated payload when the user taps submit.
  final Future<void> Function(ResourceFormPayload payload) onSubmit;

  /// Called when the user taps cancel.
  final VoidCallback onCancel;

  @override
  State<ResourceForm> createState() => _ResourceFormState();
}

class _ResourceFormState extends State<ResourceForm> {
  static final ImagePicker _picker = ImagePicker();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _periodStartController = TextEditingController();
  final TextEditingController _periodEndController = TextEditingController();

  ResourceStatus _selectedStatus = ResourceStatus.available;
  ResourceTypeModel? _selectedResourceType;
  String? _selectedImagePath;
  String? _existingImageUrl;

  final List<DateTimeRange> _blockedPeriods = [];
  late DateTime _periodStartDate;
  late DateTime _periodEndDate;

  final Map<String, List<bool>> _weeklyBlockedSessions = {
    'monday': List<bool>.filled(6, false),
    'tuesday': List<bool>.filled(6, false),
    'wednesday': List<bool>.filled(6, false),
    'thursday': List<bool>.filled(6, false),
    'friday': List<bool>.filled(6, false),
    'saturday': List<bool>.filled(6, false),
    'sunday': List<bool>.filled(6, false),
  };

  final Map<String, TextEditingController> _textControllers = {};
  final Map<String, bool> _boolValues = {};
  final Map<String, String?> _enumValues = {};

  bool get _isEditing => widget.initialResource != null;

  @override
  void initState() {
    super.initState();
    _initDates();
    _prefillFromInitial();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final typesVM = context.read<TypesViewModel>();
      if (typesVM.resourceTypes.isEmpty && !typesVM.isLoading) {
        await typesVM.fetchResourceTypes(page: 1);
      }
      if (_isEditing) _syncSelectedTypeWithCatalog(typesVM.resourceTypes);
    });
  }

  @override
  void didUpdateWidget(covariant ResourceForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.initialResource, widget.initialResource)) {
      _prefillFromInitial();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _periodStartController.dispose();
    _periodEndController.dispose();
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // -- Prefill --

  void _initDates() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _periodStartDate = today;
    _periodEndDate = today;
    _periodStartController.text = _dateLabel(today);
    _periodEndController.text = _dateLabel(today);
  }

  void _prefillFromInitial() {
    final r = widget.initialResource;
    if (r == null) return;

    _nameController.text = r.name;
    _locationController.text = r.location ?? '';
    _selectedStatus = r.status;
    _selectedResourceType = r.resourceType;
    _existingImageUrl = r.image;

    _blockedPeriods
      ..clear()
      ..addAll(
        r.blockedPeriods.map(
          (p) => DateTimeRange(
            start: DateTime(
              p.startDate.year,
              p.startDate.month,
              p.startDate.day,
            ),
            end: DateTime(p.endDate.year, p.endDate.month, p.endDate.day),
          ),
        ),
      );

    final schedule = r.weeklySchedule;
    _setDaySessions('monday', schedule.monday);
    _setDaySessions('tuesday', schedule.tuesday);
    _setDaySessions('wednesday', schedule.wednesday);
    _setDaySessions('thursday', schedule.thursday);
    _setDaySessions('friday', schedule.friday);
    _setDaySessions('saturday', schedule.saturday);
    _setDaySessions('sunday', schedule.sunday);

    _resetDynamicCustomFields(_selectedResourceType);
    _applyCustomFieldValuesFromResource();
  }

  void _setDaySessions(String dayKey, List<int> values) {
    final sessions = _weeklyBlockedSessions[dayKey];
    if (sessions == null) return;
    for (var i = 0; i < sessions.length; i++) {
      sessions[i] = i < values.length && values[i] == 1;
    }
  }

  void _syncSelectedTypeWithCatalog(List<ResourceTypeModel> types) {
    final id = _selectedResourceType?.id;
    if (id == null || id.isEmpty) return;

    final match = types.cast<ResourceTypeModel?>().firstWhere(
      (t) => t?.id == id,
      orElse: () => null,
    );
    if (match == null || !mounted) return;

    setState(() {
      _selectedResourceType = match;
      _resetDynamicCustomFields(match);
      _applyCustomFieldValuesFromResource();
    });
  }

  void _applyCustomFieldValuesFromResource() {
    final type = _selectedResourceType;
    final r = widget.initialResource;
    if (type == null || r == null) return;

    for (final field in type.customFields) {
      final name = field.fieldName;
      final raw = r.customFieldValues[name];
      switch (field.fieldType) {
        case CustomFieldType.string:
        case CustomFieldType.number:
          _textControllers[name]?.text = raw?.toString() ?? '';
        case CustomFieldType.boolean:
          _boolValues[name] = raw is bool
              ? raw
              : raw.toString().toLowerCase() == 'true';
        case CustomFieldType.enumType:
          final v = raw?.toString();
          _enumValues[name] = v != null && field.enumValues.contains(v)
              ? v
              : null;
      }
    }
  }

  // -- Resource type selection --

  void _onResourceTypeSelected(ResourceTypeModel? type) {
    setState(() {
      _selectedResourceType = type;
      _resetDynamicCustomFields(type);
    });
  }

  void _resetDynamicCustomFields(ResourceTypeModel? type) {
    for (final c in _textControllers.values) {
      c.dispose();
    }
    _textControllers.clear();
    _boolValues.clear();
    _enumValues.clear();

    if (type == null) return;

    for (final field in type.customFields) {
      final name = field.fieldName;
      switch (field.fieldType) {
        case CustomFieldType.string:
        case CustomFieldType.number:
          _textControllers[name] = TextEditingController(
            text: field.defaultValue?.toString() ?? '',
          );
        case CustomFieldType.boolean:
          _boolValues[name] = field.defaultValue is bool
              ? field.defaultValue as bool
              : false;
        case CustomFieldType.enumType:
          final def = field.defaultValue?.toString();
          _enumValues[name] = field.enumValues.contains(def) ? def : null;
      }
    }
  }

  // -- Image --

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      setState(() => _selectedImagePath = image.path);
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.resFormImagePickFailed)),
      );
    }
  }

  // -- Blocked periods --

  Future<void> _pickBlockedDate({required bool isStart}) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = isStart ? _periodStartDate : _periodEndDate;

    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      initialDate: initial.isBefore(today) ? today : initial,
      helpText: isStart
          ? l10n.resFormSelectStartDate
          : l10n.resFormSelectEndDate,
      confirmText: l10n.resFormSelectDate,
    );
    if (picked == null || !mounted) return;

    final normalized = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      if (isStart) {
        _periodStartDate = normalized;
        if (_periodEndDate.isBefore(_periodStartDate)) {
          _periodEndDate = _periodStartDate;
        }
      } else {
        _periodEndDate = normalized.isBefore(_periodStartDate)
            ? _periodStartDate
            : normalized;
      }
      _periodStartController.text = _dateLabel(_periodStartDate);
      _periodEndController.text = _dateLabel(_periodEndDate);
    });
  }

  void _addBlockedPeriod() {
    setState(() {
      _blockedPeriods.add(
        DateTimeRange(start: _periodStartDate, end: _periodEndDate),
      );
      _resetBlockedPeriodSelection();
    });
  }

  void _resetBlockedPeriodSelection({bool clearAll = false}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _periodStartDate = today;
    _periodEndDate = today;
    _periodStartController.text = _dateLabel(today);
    _periodEndController.text = _dateLabel(today);
    if (clearAll) _blockedPeriods.clear();
  }

  // -- Weekly schedule --

  void _toggleSession({
    required String dayKey,
    required int sessionIndex,
    required bool blocked,
  }) {
    setState(() => _weeklyBlockedSessions[dayKey]![sessionIndex] = blocked);
  }

  // -- Helpers --

  String _dateLabel(DateTime date) {
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '${date.year}-$mm-$dd';
  }

  String _dayLabel(String dayKey, AppLocalizations l10n) {
    return switch (dayKey) {
      'monday' => l10n.dayMonday,
      'tuesday' => l10n.dayTuesday,
      'wednesday' => l10n.dayWednesday,
      'thursday' => l10n.dayThursday,
      'friday' => l10n.dayFriday,
      'saturday' => l10n.daySaturday,
      'sunday' => l10n.daySunday,
      _ => dayKey,
    };
  }

  /// For edit mode: ensures the current type appears in the dropdown.
  List<ResourceTypeModel> _resourceTypeOptions(List<ResourceTypeModel> types) {
    final options = <ResourceTypeModel>[];
    final selected = _selectedResourceType;
    if (selected != null) options.add(selected);
    for (final t in types) {
      if (!options.any((o) => o.id == t.id)) options.add(t);
    }
    return options;
  }

  // -- Build --

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final typesVM = context.watch<TypesViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final typeOptions = _isEditing
        ? _resourceTypeOptions(typesVM.resourceTypes)
        : typesVM.resourceTypes;

    // Keep selected type in sync with catalog during edit
    if (_isEditing) {
      final id = _selectedResourceType?.id;
      if (id != null && id.isNotEmpty) {
        final match = typesVM.resourceTypes
            .cast<ResourceTypeModel?>()
            .firstWhere(
              (t) => t?.id == id,
              orElse: () => null,
            );
        if (match != null && !identical(match, _selectedResourceType)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncSelectedTypeWithCatalog(typesVM.resourceTypes);
          });
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(widget.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Step 1: Resource info
              Text(l10n.resFormStep1of6, style: textTheme.titleSmall),
              Text(l10n.resFormResourceInfo, style: textTheme.titleMedium),
              ResourceInfoSection(
                nameController: _nameController,
                locationController: _locationController,
                selectedStatus: _selectedStatus,
                onStatusChanged: (v) => setState(() => _selectedStatus = v),
              ),

              // Step 2: Image
              Text(l10n.resFormStep2of6, style: textTheme.titleSmall),
              Text(l10n.resFormResourceImage, style: textTheme.titleMedium),
              ResourceImageSection(
                selectedImagePath: _selectedImagePath,
                existingImageUrl: _existingImageUrl,
                onPickImage: _pickImage,
                onRemoveImage: () => setState(() {
                  _selectedImagePath = null;
                  _existingImageUrl = null;
                }),
              ),

              // Step 3: Resource type
              Text(l10n.resFormStep3of6, style: textTheme.titleSmall),
              Text(
                l10n.resFormResourceTypeSelection,
                style: textTheme.titleMedium,
              ),
              ResourceTypeSection(
                selectedType: _selectedResourceType,
                resourceTypes: typeOptions,
                onChanged: _onResourceTypeSelected,
              ),
              if (typesVM.isLoading) const LinearProgressIndicator(),

              // Step 4: Custom fields
              Text(l10n.resFormStep4of6, style: textTheme.titleSmall),
              Text(l10n.resFormCustomFields, style: textTheme.titleMedium),
              CustomFieldsSection(
                resourceType: _selectedResourceType,
                textControllers: _textControllers,
                boolValues: _boolValues,
                enumValues: _enumValues,
                onBoolChanged: (n, v) => setState(() => _boolValues[n] = v),
                onEnumChanged: (n, v) => setState(() => _enumValues[n] = v),
              ),

              // Step 5: Blocked periods
              Text(l10n.resFormStep5of6, style: textTheme.titleSmall),
              Text(l10n.resFormBlockedPeriods, style: textTheme.titleMedium),
              LeftBorderContainer(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text(
                          l10n.resFormBlockedPeriodsHelp,
                        ),
                        Text(
                          l10n.resFormStartDate,
                          style: textTheme.titleSmall,
                        ),
                        TextFormField(
                          controller: _periodStartController,
                          readOnly: true,
                          onTap: () => _pickBlockedDate(isStart: true),
                          decoration: InputDecoration(
                            hintText: l10n.resFormSelectStartDay,
                            suffixIcon: const Icon(Icons.event),
                          ),
                        ),
                        Text(l10n.resFormEndDate, style: textTheme.titleSmall),
                        TextFormField(
                          controller: _periodEndController,
                          readOnly: true,
                          onTap: () => _pickBlockedDate(isStart: false),
                          decoration: InputDecoration(
                            hintText: l10n.resFormSelectEndDay,
                            suffixIcon: const Icon(Icons.event),
                          ),
                        ),
                        Center(
                          child: FilledButton.tonalIcon(
                            onPressed: _addBlockedPeriod,
                            icon: const Icon(Icons.event_busy),
                            label: Text(l10n.resFormAddBlockedPeriod),
                          ),
                        ),
                        Center(
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () =>
                                  _resetBlockedPeriodSelection(clearAll: true),
                            ),
                            icon: const Icon(Icons.restart_alt),
                            label: Text(l10n.resFormResetBlockedPeriods),
                          ),
                        ),
                        if (_blockedPeriods.isEmpty)
                          Text(
                            l10n.resFormNoBlockedPeriods,
                            style: textTheme.bodyMedium,
                          ),
                        if (_blockedPeriods.isNotEmpty)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Table(
                              border: TableBorder.all(
                                color: Theme.of(context).dividerColor,
                              ),
                              defaultVerticalAlignment:
                                  TableCellVerticalAlignment.middle,
                              columnWidths: const {
                                0: FixedColumnWidth(140),
                                1: FixedColumnWidth(140),
                                2: FixedColumnWidth(90),
                              },
                              children: [
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                                  ),
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Text(l10n.resFormStartDay),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Text(l10n.resFormEndDay),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Text(l10n.resFormAction),
                                    ),
                                  ],
                                ),
                                ..._blockedPeriods.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final period = entry.value;
                                  return TableRow(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(_dateLabel(period.start)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(_dateLabel(period.end)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(2),
                                        child: IconButton(
                                          tooltip: l10n.resFormRemovePeriod,
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          onPressed: () => setState(
                                            () =>
                                                _blockedPeriods.removeAt(index),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Step 6: Weekly schedule
              Text(l10n.resFormStep6of6, style: textTheme.titleSmall),
              Text(l10n.resFormWeeklyTimetable, style: textTheme.titleMedium),
              LeftBorderContainer(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text(
                          l10n.resFormWeeklyScheduleHelp,
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final minWidth = constraints.maxWidth < 980
                                ? 980.0
                                : constraints.maxWidth;
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minWidth: minWidth),
                                child: Table(
                                  border: TableBorder.all(
                                    color: Theme.of(context).dividerColor,
                                  ),
                                  defaultVerticalAlignment:
                                      TableCellVerticalAlignment.middle,
                                  columnWidths: const {
                                    0: FixedColumnWidth(110),
                                  },
                                  children: [
                                    TableRow(
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surfaceContainerHighest,
                                      ),
                                      children: [
                                        Padding(
                                          padding: EdgeInsets.all(8),
                                          child: Text(l10n.resFormDayColumn),
                                        ),
                                        ...SessionSlot.defaults.map(
                                          (s) => Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: Text(
                                              '${s.label}\n${s.time}',
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    ..._weeklyBlockedSessions.keys.map((
                                      dayKey,
                                    ) {
                                      final sessions =
                                          _weeklyBlockedSessions[dayKey]!;
                                      return TableRow(
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: Text(
                                              _dayLabel(dayKey, l10n),
                                              style: textTheme.bodySmall,
                                            ),
                                          ),
                                          ...SessionSlot.defaults.map((slot) {
                                            final isBlocked =
                                                sessions[slot.index];
                                            return Padding(
                                              padding: const EdgeInsets.all(6),
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                onTap: () => _toggleSession(
                                                  dayKey: dayKey,
                                                  sessionIndex: slot.index,
                                                  blocked: !isBlocked,
                                                ),
                                                child: Container(
                                                  alignment: Alignment.center,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 8,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    color: isBlocked
                                                        ? Colors.red.shade100
                                                        : Theme.of(
                                                            context,
                                                          ).colorScheme.surface,
                                                    border: Border.all(
                                                      color: isBlocked
                                                          ? Colors.red.shade700
                                                          : Theme.of(
                                                              context,
                                                            ).dividerColor,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    isBlocked
                                                        ? Icons.block
                                                        : Icons.check,
                                                    size: 18,
                                                    color: isBlocked
                                                        ? Colors.red.shade800
                                                        : Theme.of(
                                                            context,
                                                          ).colorScheme.outline,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Actions
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.isLoading ? null : _submit,
                  icon: widget.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(_isEditing ? Icons.edit : Icons.save),
                  label: Text(widget.submitLabel),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: widget.isLoading ? null : widget.onCancel,
                  icon: const Icon(Icons.cancel),
                  label: Text(l10n.typeFormCancel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -- Submit --

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = AppLocalizations.of(context)!;
    final type = _selectedResourceType;
    final typeId = type?.id;
    if (type == null || typeId == null || typeId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.resFormInvalidType),
        ),
      );
      return;
    }

    // Collect custom field values
    final customValues = <String, dynamic>{};
    for (final field in type.customFields) {
      final name = field.fieldName;
      switch (field.fieldType) {
        case CustomFieldType.string:
          final v = _textControllers[name]?.text.trim() ?? '';
          if (v.isNotEmpty) customValues[name] = v;
        case CustomFieldType.number:
          final raw = _textControllers[name]?.text.trim() ?? '';
          if (raw.isNotEmpty) {
            final parsed = num.tryParse(raw);
            if (parsed != null) customValues[name] = parsed;
          }
        case CustomFieldType.boolean:
          customValues[name] = _boolValues[name] ?? false;
        case CustomFieldType.enumType:
          final v = _enumValues[name];
          if (v != null && v.isNotEmpty) customValues[name] = v;
      }
    }

    // Build blocked periods payload
    final blockedPayload = _blockedPeriods
        .map(
          (p) => {
            'startDate': DateTime(
              p.start.year,
              p.start.month,
              p.start.day,
            ).toIso8601String(),
            'endDate': DateTime(
              p.end.year,
              p.end.month,
              p.end.day,
            ).toIso8601String(),
          },
        )
        .toList();

    // Build weekly schedule payload
    final hasAnyBlocked = _weeklyBlockedSessions.values
        .expand((s) => s)
        .any((b) => b);
    final weeklyPayload = hasAnyBlocked
        ? _weeklyBlockedSessions.map(
            (day, blocked) =>
                MapEntry(day, blocked.map((b) => b ? 1 : 0).toList()),
          )
        : null;

    await widget.onSubmit(
      ResourceFormPayload(
        name: _nameController.text.trim(),
        resourceTypeId: typeId,
        status: _selectedStatus,
        customFieldValues: customValues,
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        imagePath: _selectedImagePath,
        blockedPeriods: blockedPayload.isEmpty ? null : blockedPayload,
        weeklySchedule: weeklyPayload,
      ),
    );
  }
}
