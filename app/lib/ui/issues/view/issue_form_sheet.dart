import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../l10n/app_localizations.dart';

import '../../../data/models/issue/issue_model.dart';
import '../../../data/models/resource/resource_model.dart';
import '../../../data/models/type/resource_type_model.dart';
import '../../../data/repositories/resource_repository.dart';
import '../../../data/repositories/resource_type_repository.dart';
import '../view_model/teacher_club_issue_view_model.dart';

/// Bottom sheet form for reporting a new issue.
///
/// Step 1 – choose a resource type from a dropdown (all types, A→Z).
/// Step 2 – choose a resource filtered by that type (A→Z).
/// Step 3 – choose issue type via chips.
/// Step 4 – write a description and attach optional photos.
///
/// When [resource] is provided the two selectors are locked (pre-filled).
class IssueFormSheet extends StatefulWidget {
  final ResourceModel? resource;
  final VoidCallback? onSuccess;

  const IssueFormSheet({super.key, this.resource, this.onSuccess});

  @override
  State<IssueFormSheet> createState() => _IssueFormSheetState();
}

class _IssueFormSheetState extends State<IssueFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  // ── Resource types ─────────────────────────────────────────────────────────
  List<ResourceTypeModel> _allTypes = [];
  String? _selectedTypeId; // we store the id, not the object
  bool _isLoadingTypes = false;
  String? _typesError;

  // ── Resources scoped to selected type ────────────────────────────────────
  List<ResourceModel> _resourcesForType = [];
  String? _selectedResourceId; // same: store the id
  bool _isLoadingResources = false;

  // ── Issue type ─────────────────────────────────────────────────────────────
  IssueType _selectedIssueType = IssueType.malfunction;

  // ── Photos ─────────────────────────────────────────────────────────────────
  final List<String> _imagePaths = [];
  final _picker = ImagePicker();

  // ── Local error ────────────────────────────────────────────────────────────
  String? _localError;

  bool get _isPreFilled => widget.resource != null;

  // ── Convenience lookups ────────────────────────────────────────────────────
  ResourceTypeModel? get _selectedType =>
      _allTypes.where((t) => t.id == _selectedTypeId).firstOrNull;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    if (_isPreFilled) {
      // Pre-fill both levels from the passed resource.
      _selectedResourceId = widget.resource!.id;
      _selectedTypeId = widget.resource!.resourceType.id;
    }
    // Always load types so the list is ready (needed even in pre-filled mode
    // to display the type name correctly from _allTypes).
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTypes());
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  // ── Data fetching ──────────────────────────────────────────────────────────

  Future<void> _loadTypes() async {
    setState(() {
      _isLoadingTypes = true;
      _typesError = null;
    });
    try {
      final repo = context.read<ResourceTypeRepository>();
      // Fetch up to 200 types — enough for any realistic dataset.
      final page = await repo.getResourceTypes(limit: 200);
      if (!mounted) return;
      final sorted = [...page.data]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      setState(() => _allTypes = sorted);

      // If pre-filled, also load the resources for the pre-set type so the
      // resource chip renders correctly.
      if (_isPreFilled && _selectedTypeId != null) {
        await _loadResourcesForTypeId(_selectedTypeId!);
      }
    } catch (_) {
      if (mounted) setState(() => _typesError = 'Failed to load types.');
    } finally {
      if (mounted) setState(() => _isLoadingTypes = false);
    }
  }

  Future<void> _loadResourcesForTypeId(String typeId) async {
    setState(() {
      _isLoadingResources = true;
      // Keep the current selection only when pre-filling; otherwise reset.
      if (!_isPreFilled) _selectedResourceId = null;
      _resourcesForType = [];
    });
    try {
      final repo = context.read<ResourceRepository>();
      final page = await repo.getResources(
        resourceType: typeId,
        limit: 200,
        status: 'available', // only bookable resources make sense here
      );
      if (!mounted) return;
      final sorted = [...page.data]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      setState(() => _resourcesForType = sorted);
    } catch (_) {
      // silent – dropdown stays empty
    } finally {
      if (mounted) setState(() => _isLoadingResources = false);
    }
  }

  // ── Handlers ───────────────────────────────────────────────────────────────

  void _onTypeIdChanged(String? typeId) {
    if (typeId == null || typeId == _selectedTypeId) return;
    setState(() {
      _selectedTypeId = typeId;
      _selectedResourceId = null;
      _resourcesForType = [];
      _localError = null;
    });
    _loadResourcesForTypeId(typeId);
  }

  void _onResourceIdChanged(String? resourceId) {
    setState(() {
      _selectedResourceId = resourceId;
      _localError = null;
    });
  }

  // ── Images ─────────────────────────────────────────────────────────────────

  Future<void> _pickGallery() async {
    final l10n = AppLocalizations.of(context)!;
    if (_imagePaths.length >= 5) {
      _setError(l10n.max5Photos);
      return;
    }
    final picked = await _picker.pickMultiImage(imageQuality: 75);
    if (picked.isEmpty) return;
    final allowed = 5 - _imagePaths.length;
    setState(() =>
        _imagePaths.addAll(picked.take(allowed).map((x) => x.path)));
  }

  Future<void> _pickCamera() async {
    if (_imagePaths.length >= 5) {
      _setError('You can attach at most 5 photos.');
      return;
    }
    final picked = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 75);
    if (picked == null) return;
    setState(() => _imagePaths.add(picked.path));
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  void _setError(String msg) => setState(() => _localError = msg);

  Future<void> _submit() async {
    setState(() => _localError = null);
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedTypeId == null) {
      _setError(l10n.pleaseSelectResourceType);
      return;
    }
    if (_selectedResourceId == null) {
      _setError(l10n.pleaseSelectResource);
      return;
    }

    final token = await TeacherClubIssueViewModel.getToken();
    if (token == null || !mounted) return;

    final success =
        await context.read<TeacherClubIssueViewModel>().createIssue(
              token: token,
              resourceId: _selectedResourceId!,
              type: _selectedIssueType,
              description: _descriptionController.text.trim(),
              imagePaths: List.unmodifiable(_imagePaths),
            );

    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      widget.onSuccess?.call();
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TeacherClubIssueViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    // Surface VM errors.
    final vmError = vm.errorMessage;
    if (vmError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(vmError),
          backgroundColor: cs.error,
          behavior: SnackBarBehavior.floating,
        ));
        vm.clearError();
      });
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ─────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.reportAnIssue,
                        style: tt.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Step 1 — Resource type ──────────────────────────────────
              _StepLabel(number: '1', label: l10n.resourceType, cs: cs, tt: tt),
              const SizedBox(height: 8),
              if (_isPreFilled)
                _ReadOnlyChip(
                  icon: Icons.category_outlined,
                  text: _selectedType?.name ??
                      widget.resource!.resourceType.name,
                  cs: cs,
                  tt: tt,
                )
              else if (_isLoadingTypes)
                _StatusField(
                    text: l10n.loadingTypes, loading: true, cs: cs, tt: tt)
              else if (_typesError != null)
                _StatusField(
                    text: _typesError!, loading: false, cs: cs, tt: tt)
              else
                _IdDropdown(
                  selectedId: _selectedTypeId,
                  items: _allTypes
                      .map((t) => _IdItem(
                            id: t.id ?? '',
                            primary: t.name,
                            secondary: null,
                          ))
                      .toList(),
                  hint: l10n.selectAResourceType,
                  prefixIcon: Icons.category_outlined,
                  onChanged: _onTypeIdChanged,
                  cs: cs,
                  tt: tt,
                ),
              const SizedBox(height: 16),

              // ── Step 2 — Resource ───────────────────────────────────────
              _StepLabel(number: '2', label: l10n.resource, cs: cs, tt: tt),
              const SizedBox(height: 8),
              if (_isPreFilled)
                _ReadOnlyChip(
                  icon: Icons.meeting_room_outlined,
                  text: widget.resource!.name,
                  secondary: widget.resource!.location,
                  cs: cs,
                  tt: tt,
                )
              else if (_selectedTypeId == null)
                _StatusField(
                    text: l10n.selectATypeFirst,
                    loading: false,
                    locked: true,
                    cs: cs,
                    tt: tt)
              else if (_isLoadingResources)
                _StatusField(
                    text: l10n.loadingResources,
                    loading: true,
                    cs: cs,
                    tt: tt)
              else if (_resourcesForType.isEmpty)
                _StatusField(
                    text: l10n.noResourcesAvailableForThisType,
                    loading: false,
                    cs: cs,
                    tt: tt)
              else
                _IdDropdown(
                  selectedId: _selectedResourceId,
                  items: _resourcesForType
                      .map((r) => _IdItem(
                            id: r.id ?? '',
                            primary: r.name,
                            secondary: r.location,
                          ))
                      .toList(),
                  hint: l10n.selectAResource,
                  prefixIcon: Icons.meeting_room_outlined,
                  onChanged: _onResourceIdChanged,
                  cs: cs,
                  tt: tt,
                ),
              const SizedBox(height: 16),

              // ── Step 3 — Issue type ─────────────────────────────────────
              _StepLabel(number: '3', label: l10n.issueType, cs: cs, tt: tt),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: IssueType.values.map((t) {
                  final sel = _selectedIssueType == t;
                  return ChoiceChip(
                    avatar: Icon(_issueTypeIcon(t),
                        size: 16,
                        color: sel
                            ? cs.onPrimaryContainer
                            : cs.onSurfaceVariant),
                    label: Text(t.label),
                    selected: sel,
                    onSelected: (_) =>
                        setState(() => _selectedIssueType = t),
                    selectedColor: cs.primaryContainer,
                    labelStyle: TextStyle(
                      color:
                          sel ? cs.onPrimaryContainer : cs.onSurface,
                      fontWeight:
                          sel ? FontWeight.w600 : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Step 4 — Description ────────────────────────────────────
              _StepLabel(
                  number: '4', label: l10n.description, cs: cs, tt: tt),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: l10n.describeTheIssueInDetail,
                  filled: true,
                  fillColor: cs.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return l10n.descriptionRequired;
                  }
                  if (v.trim().length < 10) {
                    return  l10n.pleaseProvideMoreDetail;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Photos ──────────────────────────────────────────────────
              Row(
                children: [
                  Text(l10n.photosOptional, style: tt.labelLarge),
                  const Spacer(),
                  Text('${_imagePaths.length}/5',
                      style: tt.bodySmall?.copyWith(
                          color: cs.onSurface.withValues(alpha: 0.5))),
                ],
              ),
              const SizedBox(height: 8),
              if (_imagePaths.isNotEmpty) ...[
                SizedBox(
                  height: 90,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _imagePaths.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 8),
                    itemBuilder: (_, i) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(File(_imagePaths[i]),
                              width: 90, height: 90, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(
                                () => _imagePaths.removeAt(i)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.close,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_imagePaths.length < 5)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.photo_library_outlined,
                          size: 18),
                      label: const Text('Gallery'),
                      onPressed: _pickGallery,
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt_outlined,
                          size: 18),
                      label: const Text('Camera'),
                      onPressed: _pickCamera,
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10)),
                    ),
                  ),
                ]),
              const SizedBox(height: 20),

              // ── Local error ─────────────────────────────────────────────
              if (_localError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline,
                          color: cs.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_localError!,
                            style: TextStyle(
                                color: cs.error, fontSize: 13)),
                      ),
                      GestureDetector(
                        onTap: () =>
                            setState(() => _localError = null),
                        child: Icon(Icons.close,
                            size: 14, color: cs.error),
                      ),
                    ],
                  ),
                ),

              // ── Submit ──────────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: vm.isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                      vm.isCreating ? l10n.submitting : l10n.submitReport),
                  style: FilledButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: vm.isCreating ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// _IdItem — lightweight data class used as dropdown items
// ═════════════════════════════════════════════════════════════════════════════

class _IdItem {
  final String id;
  final String primary;
  final String? secondary;
  const _IdItem(
      {required this.id, required this.primary, this.secondary});
}

// ═════════════════════════════════════════════════════════════════════════════
// _IdDropdown — DropdownButton keyed by String id (avoids reference equality)
// ═════════════════════════════════════════════════════════════════════════════

class _IdDropdown extends StatelessWidget {
  final String? selectedId;
  final List<_IdItem> items;
  final String hint;
  final IconData prefixIcon;
  final ValueChanged<String?> onChanged;
  final ColorScheme cs;
  final TextTheme tt;

  const _IdDropdown({
    required this.selectedId,
    required this.items,
    required this.hint,
    required this.prefixIcon,
    required this.onChanged,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    // Guard: ensure selectedId is actually in the list so Flutter doesn't
    // throw an assertion error.
    final validId = items.any((i) => i.id == selectedId) ? selectedId : null;

    return DropdownButtonFormField<String>(
      value: validId,
      isExpanded: true,
      hint: Row(
        children: [
          Icon(prefixIcon,
              size: 18,
              color: cs.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 8),
          Text(hint,
              style: tt.bodyMedium?.copyWith(
                  color: cs.onSurface.withValues(alpha: 0.4))),
        ],
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: cs.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
      icon: Icon(Icons.arrow_drop_down,
          color: cs.onSurface.withValues(alpha: 0.6)),
      borderRadius: BorderRadius.circular(12),
      menuMaxHeight: 280,
      items: items
          .map((item) => DropdownMenuItem<String>(
                value: item.id,
                child: Row(
                  children: [
                    Icon(prefixIcon,
                        size: 16,
                        color:
                            cs.onSurface.withValues(alpha: 0.55)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(item.primary,
                              style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis),
                          if (item.secondary != null &&
                              item.secondary!.isNotEmpty)
                            Text(item.secondary!,
                                style: tt.bodySmall?.copyWith(
                                    color: cs.onSurface
                                        .withValues(alpha: 0.5)),
                                overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Small helper widgets
// ═════════════════════════════════════════════════════════════════════════════

class _StepLabel extends StatelessWidget {
  final String number;
  final String label;
  final ColorScheme cs;
  final TextTheme tt;

  const _StepLabel(
      {required this.number,
      required this.label,
      required this.cs,
      required this.tt});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
                color: cs.primary, shape: BoxShape.circle),
            child: Center(
              child: Text(number,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: tt.labelLarge),
        ],
      );
}

/// Greyed-out field used for "locked", "loading" and "empty" states.
class _StatusField extends StatelessWidget {
  final String text;
  final bool loading;
  final bool locked;
  final ColorScheme cs;
  final TextTheme tt;

  const _StatusField({
    required this.text,
    required this.loading,
    this.locked = false,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          if (loading)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: cs.primary),
            )
          else if (locked)
            Icon(Icons.lock_outline,
                size: 16,
                color: cs.onSurface.withValues(alpha: 0.35))
          else
            Icon(Icons.info_outline,
                size: 16,
                color: cs.onSurface.withValues(alpha: 0.35)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: tt.bodyMedium?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.45))),
          ),
        ],
      ),
    );
  }
}

/// Read-only chip shown when the form is opened with a pre-filled resource.
class _ReadOnlyChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? secondary;
  final ColorScheme cs;
  final TextTheme tt;

  const _ReadOnlyChip({
    required this.icon,
    required this.text,
    this.secondary,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.primaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: cs.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: cs.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text,
                      style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onPrimaryContainer)),
                  if (secondary != null && secondary!.isNotEmpty)
                    Text(secondary!,
                        style: tt.bodySmall?.copyWith(
                            color: cs.onPrimaryContainer
                                .withValues(alpha: 0.65))),
                ],
              ),
            ),
            Icon(Icons.lock_outline,
                size: 14,
                color: cs.primary.withValues(alpha: 0.5)),
          ],
        ),
      );
}

// ── Issue type icon map ───────────────────────────────────────────────────────

IconData _issueTypeIcon(IssueType type) {
  switch (type) {
    case IssueType.damage:
      return Icons.broken_image_outlined;
    case IssueType.malfunction:
      return Icons.build_outlined;
    case IssueType.conflict:
      return Icons.people_alt_outlined;
    case IssueType.other:
      return Icons.more_horiz_rounded;
  }
}