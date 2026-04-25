import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/resource/resource_model.dart';
import '../view_model/teacher_club_reservation_view_model.dart';

/// Bottom sheet form for creating a new reservation.
///
/// Shown when the user taps "Reserve this resource" on [ResourceDetailView].
/// On success, pops and triggers navigation to the reservations tab.
class ReservationFormSheet extends StatefulWidget {
  final ResourceModel resource;
  final VoidCallback onSuccess; // called after successful creation

  const ReservationFormSheet({
    super.key,
    required this.resource,
    required this.onSuccess,
  });

  @override
  State<ReservationFormSheet> createState() => _ReservationFormSheetState();
}

class _ReservationFormSheetState extends State<ReservationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _purposeController = TextEditingController();
  final _sectionController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  @override
  void dispose() {
    _purposeController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart
          ? const TimeOfDay(hour: 8, minute: 0)
          : const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      _showError('Please select a date.');
      return;
    }
    if (_startTime == null || _endTime == null) {
      _showError('Please select start and end times.');
      return;
    }

    final start = _combine(_selectedDate!, _startTime!);
    final end = _combine(_selectedDate!, _endTime!);

    if (!end.isAfter(start)) {
      _showError('End time must be after start time.');
      return;
    }

    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;

    final vm = context.read<TeacherClubReservationViewModel>();
    final success = await vm.createReservation(
      token: token,
      resourceId: widget.resource.id!,
      startTime: start,
      endTime: end,
      purpose: _purposeController.text.trim().isEmpty
          ? null
          : _purposeController.text.trim(),
      section: _sectionController.text.trim().isEmpty
          ? null
          : _sectionController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      Navigator.pop(context);
      widget.onSuccess();
    }
    // error is shown via SnackBar in the parent
  }

  String? _localError;

  void _showError(String msg) {
    setState(() => _localError = msg);
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeacherClubReservationViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // surface errors
    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        viewModel.clearError();
      });
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New Reservation',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.resource.name,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Date ─────────────────────────────────────────────────────
              Text('Date', style: textTheme.labelLarge),
              const SizedBox(height: 6),
              _PickerTile(
                icon: Icons.calendar_today_outlined,
                label: _selectedDate != null
                    ? DateFormat('EEE, dd MMM yyyy').format(_selectedDate!)
                    : 'Select date',
                isSelected: _selectedDate != null,
                onTap: () {
                  _pickDate();
                  setState(() => _localError = null);
                },
              ),
              const SizedBox(height: 16),

              // ── Time slots ───────────────────────────────────────────────
              Text('Time', style: textTheme.labelLarge),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.access_time_rounded,
                      label: _startTime != null
                          ? _formatTime(_startTime!)
                          : 'Start',
                      isSelected: _startTime != null,
                      onTap: () {
                        _pickTime(isStart: true);
                        setState(() => _localError = null);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '→',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.access_time_rounded,
                      label: _endTime != null ? _formatTime(_endTime!) : 'End',
                      isSelected: _endTime != null,
                      onTap: () {
                        _pickTime(isStart: false);
                        setState(() => _localError = null);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Purpose ──────────────────────────────────────────────────
              Text('Purpose (optional)', style: textTheme.labelLarge),
              const SizedBox(height: 6),
              TextFormField(
                controller: _purposeController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g. TP Informatique S4',
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Section ──────────────────────────────────────────────────
              Text('Section / Club (optional)', style: textTheme.labelLarge),
              const SizedBox(height: 6),
              TextFormField(
                controller: _sectionController,
                decoration: InputDecoration(
                  hintText: 'e.g. LST-INFO-S4 or Robotics Club',
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              if (_localError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.error,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _localError!,
                          style: TextStyle(
                            color: colorScheme.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _localError = null),
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ),
              // ── Submit ───────────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: viewModel.isCreating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.event_available_rounded),
                  label: Text(
                    viewModel.isCreating
                        ? 'Submitting...'
                        : 'Confirm Reservation',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: viewModel.isCreating ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Picker tile ───────────────────────────────────────────────────────────────

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.4)
                : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w600 : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
