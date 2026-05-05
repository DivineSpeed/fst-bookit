import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../reservations/view_model/teacher_club_reservation_view_model.dart';
import '../../resources/models/session_slot.dart';

/// Bottom sheet form for creating a new reservation.
///
/// Step 1 – pick a date.
/// Step 2 – pick a session slot from the availability table for that day.
///           Slots blocked by the weekly schedule or a blocked period are
///           shown as unavailable and cannot be tapped.
/// Step 3 – optional purpose / section, then submit.
class ReservationFormSheet extends StatefulWidget {
  final ResourceModel resource;
  final VoidCallback onSuccess;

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
  int? _selectedSlotIndex;
  String? _localError;

  @override
  void dispose() {
    _purposeController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  // ── Session availability ───────────────────────────────────────────────────

  List<int> _weekdaySessions(DateTime date) {
    final s = widget.resource.weeklySchedule;
    return switch (date.weekday) {
      DateTime.monday    => s.monday,
      DateTime.tuesday   => s.tuesday,
      DateTime.wednesday => s.wednesday,
      DateTime.thursday  => s.thursday,
      DateTime.friday    => s.friday,
      DateTime.saturday  => s.saturday,
      DateTime.sunday    => s.sunday,
      _                  => [],
    };
  }

  bool _isDateBlocked(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    for (final bp in widget.resource.blockedPeriods) {
      final start = DateTime(bp.startDate.year, bp.startDate.month, bp.startDate.day);
      final end   = DateTime(bp.endDate.year,   bp.endDate.month,   bp.endDate.day);
      if (!d.isBefore(start) && !d.isAfter(end)) return true;
    }
    return false;
  }

  bool _isSlotAvailable(DateTime date, int slotIndex) {
    if (_isDateBlocked(date)) return false;
    final sessions = _weekdaySessions(date);
    if (sessions.isEmpty) return true;
    if (slotIndex >= sessions.length) return true;
    return sessions[slotIndex] == 0;
  }

  // ── Time extraction ────────────────────────────────────────────────────────

  DateTime _slotDateTime(DateTime date, int index, {required bool start}) {
    final slot  = SessionSlot.defaults[index];
    final parts = slot.time.split(' - ');
    final hm    = (start ? parts[0] : parts[1]).trim().split(':');
    return DateTime(date.year, date.month, date.day,
        int.parse(hm[0]), int.parse(hm[1]));
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _setError(String msg) => setState(() => _localError = msg);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate:   DateTime.now(),
      lastDate:    DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate     = picked;
      _selectedSlotIndex = null;
      _localError       = null;
    });
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _localError = null);
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      _setError(l10n.selectDateError);
      return;
    }
    if (_selectedSlotIndex == null) {
      _setError(l10n.resFormSelectSession);
      return;
    }

    final start = _slotDateTime(_selectedDate!, _selectedSlotIndex!, start: true);
    final end   = _slotDateTime(_selectedDate!, _selectedSlotIndex!, start: false);

    final token = await TeacherClubReservationViewModel.getToken();
    if (token == null || !mounted) return;

    final success = await context.read<TeacherClubReservationViewModel>()
        .createReservation(
          token:      token,
          resourceId: widget.resource.id!,
          startTime:  start,
          endTime:    end,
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
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vm   = context.watch<TeacherClubReservationViewModel>();
    final cs   = Theme.of(context).colorScheme;
    final tt   = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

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
              // ── Header ────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.newReservation,
                            style: tt.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Text(widget.resource.name,
                            style: tt.bodyMedium?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600)),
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

              // ── Step 1 – Date ──────────────────────────────────────────
              Text(l10n.date, style: tt.labelLarge),
              const SizedBox(height: 6),
              _PickerTile(
                icon: Icons.calendar_today_outlined,
                label: _selectedDate != null
                    ? DateFormat('EEE, dd MMM yyyy').format(_selectedDate!)
                    : l10n.selectDate,
                isSelected: _selectedDate != null,
                onTap: _pickDate,
              ),
              const SizedBox(height: 20),

              // ── Step 2 – Session slots ─────────────────────────────────
              Row(
                children: [
                  Text(l10n.resFormSession, style: tt.labelLarge),
                  const Spacer(),
                  if (_selectedDate != null) ...[
                    _Legend(
                        color: cs.primary,
                        label: l10n.resFormLegendAvailable),
                    const SizedBox(width: 12),
                    _Legend(
                        color: cs.onSurface.withValues(alpha: 0.25),
                        label: l10n.resFormLegendUnavailable),
                  ],
                ],
              ),
              const SizedBox(height: 8),

              _selectedDate == null
                  ? _InfoBox(text: l10n.resFormSelectDateFirst, cs: cs, tt: tt)
                  : _SessionTable(
                      date: _selectedDate!,
                      selectedIndex: _selectedSlotIndex,
                      isAvailable: (i) =>
                          _isSlotAvailable(_selectedDate!, i),
                      onSelect: (i) => setState(() {
                        _selectedSlotIndex = i;
                        _localError = null;
                      }),
                      l10n: l10n,
                      cs: cs,
                      tt: tt,
                    ),
              const SizedBox(height: 20),

              // ── Step 3 – Purpose ───────────────────────────────────────
              Text(l10n.purposeOptional, style: tt.labelLarge),
              const SizedBox(height: 6),
              TextFormField(
                controller: _purposeController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g. TP Informatique S4',
                  filled: true,
                  fillColor: cs.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Section ────────────────────────────────────────────────
              Text(l10n.sectionOptional, style: tt.labelLarge),
              const SizedBox(height: 6),
              TextFormField(
                controller: _sectionController,
                decoration: InputDecoration(
                  hintText: 'e.g. LST-INFO-S4 or Robotics Club',
                  filled: true,
                  fillColor: cs.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Local error ────────────────────────────────────────────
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
                        onTap: () => setState(() => _localError = null),
                        child: Icon(Icons.close,
                            size: 14, color: cs.error),
                      ),
                    ],
                  ),
                ),

              // ── Submit ─────────────────────────────────────────────────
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
                      : const Icon(Icons.event_available_rounded),
                  label: Text(vm.isCreating
                      ? l10n.submitting
                      : l10n.confirmReservation),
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
// _SessionTable
// ═════════════════════════════════════════════════════════════════════════════

class _SessionTable extends StatelessWidget {
  final DateTime date;
  final int? selectedIndex;
  final bool Function(int) isAvailable;
  final void Function(int) onSelect;
  final AppLocalizations l10n;
  final ColorScheme cs;
  final TextTheme tt;

  const _SessionTable({
    required this.date,
    required this.selectedIndex,
    required this.isAvailable,
    required this.onSelect,
    required this.l10n,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    final slots = SessionSlot.defaults;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          Container(
            color: cs.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(l10n.resFormTimeSlot,
                      style: tt.labelMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Text(l10n.resFormStatus,
                        style: tt.labelMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          Divider(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: 0.4)),

          // ── Rows ────────────────────────────────────────────────────
          ...slots.asMap().entries.map((entry) {
            final index     = entry.key;
            final slot      = entry.value;
            final available = isAvailable(index);
            final isSelected = selectedIndex == index;
            return _SlotRow(
              slot: slot,
              available: available,
              isSelected: isSelected,
              isLast: index == slots.length - 1,
              onTap: available ? () => onSelect(index) : null,
              l10n: l10n,
              cs: cs,
              tt: tt,
            );
          }),
        ],
      ),
    );
  }
}

// ── Single slot row ───────────────────────────────────────────────────────────

class _SlotRow extends StatelessWidget {
  final SessionSlot slot;
  final bool available;
  final bool isSelected;
  final bool isLast;
  final VoidCallback? onTap;
  final AppLocalizations l10n;
  final ColorScheme cs;
  final TextTheme tt;

  const _SlotRow({
    required this.slot,
    required this.available,
    required this.isSelected,
    required this.isLast,
    required this.onTap,
    required this.l10n,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    if (isSelected) {
      bgColor = cs.primaryContainer.withValues(alpha: 0.55);
    } else if (!available) {
      bgColor = cs.surfaceContainerLow.withValues(alpha: 0.6);
    } else {
      bgColor = Colors.transparent;
    }

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            color: bgColor,
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // ── Time + label ───────────────────────────────────
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.label,
                        style: tt.bodySmall?.copyWith(
                          color: available
                              ? cs.onSurface.withValues(alpha: 0.55)
                              : cs.onSurface.withValues(alpha: 0.3),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        slot.time,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: available
                              ? (isSelected
                                  ? cs.primary
                                  : cs.onSurface)
                              : cs.onSurface.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Status badge ───────────────────────────────────
                Expanded(
                  flex: 2,
                  child: Center(
                    child: isSelected
                        ? _Badge(
                            label: l10n.resFormSlotSelected,
                            bg: cs.primary,
                            fg: cs.onPrimary,
                            bold: true,
                          )
                        : available
                            ? _Badge(
                                label: l10n.resFormSlotAvailable,
                                bg: const Color(0xFFEAF3DE),
                                fg: const Color(0xFF3B6D11),
                                bold: false,
                              )
                            : _Badge(
                                label: l10n.resFormSlotUnavailable,
                                bg: cs.surfaceContainerHighest,
                                fg: cs.onSurface.withValues(alpha: 0.4),
                                bold: false,
                              ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: 0.35)),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Small helpers
// ═════════════════════════════════════════════════════════════════════════════

class _Badge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final bool bold;
  const _Badge(
      {required this.label,
      required this.bg,
      required this.fg,
      required this.bold});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight:
                  bold ? FontWeight.bold : FontWeight.w600),
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
        ],
      );
}

class _InfoBox extends StatelessWidget {
  final String text;
  final ColorScheme cs;
  final TextTheme tt;
  const _InfoBox(
      {required this.text, required this.cs, required this.tt});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline,
                size: 16,
                color: cs.onSurface.withValues(alpha: 0.4)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: tt.bodySmall?.copyWith(
                      color:
                          cs.onSurface.withValues(alpha: 0.5))),
            ),
          ],
        ),
      );
}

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
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primaryContainer
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? cs.primary.withValues(alpha: 0.4)
                : cs.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: isSelected
                    ? cs.onPrimaryContainer
                    : cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(
                      color: isSelected
                          ? cs.onPrimaryContainer
                          : cs.onSurfaceVariant,
                      fontWeight:
                          isSelected ? FontWeight.w600 : null,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Spacer(),
            Icon(Icons.edit_calendar_outlined,
                size: 16,
                color: isSelected
                    ? cs.onPrimaryContainer
                    : cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}