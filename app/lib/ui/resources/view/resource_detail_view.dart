import 'package:flutter/material.dart';

import '../../../data/models/resource/resource_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/left_border_container.dart';
import '../models/session_slot.dart';

import 'package:provider/provider.dart';
import '../../reservations/view_model/teacher_club_reservation_view_model.dart';
import '../../reservations/view/reservation_form_sheet.dart';
import '../../navbar/view_model/navbar_view_model.dart';

class ResourceDetailView extends StatelessWidget {
  /// /resources/details
  static const String routeName = '/resources/details';

  final ResourceModel resource;

  const ResourceDetailView({super.key, required this.resource});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    final weeklyRows = _weeklyScheduleRows(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resDetailTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: resource.image != null && resource.image!.trim().isNotEmpty
                  ? Image.network(
                      resource.image!,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _imagePlaceholder(),
                    )
                  : _imagePlaceholder(height: 210),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pill(
                  resource.resourceType.name.toUpperCase(),
                  Colors.blueGrey,
                ),
                _pill(
                  _localizedStatus(resource.status, l10n).toUpperCase(),
                  resource.status.color,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _sectionCard(
              context: context,
              title: l10n.resDetailOverview,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resource.name,
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          resource.location?.trim().isNotEmpty == true
                              ? resource.location!
                              : l10n.resNoLocation,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context: context,
              title: l10n.resDetailFields,
              child: resource.customFieldValues.isEmpty
                  ? Text(
                      l10n.resDetailNoFields,
                      style: textTheme.bodyMedium,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: resource.customFieldValues.entries
                          .map(
                            (entry) => _fieldRow(
                              label: entry.key,
                              value: _displayValue(entry.value),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context: context,
              title: l10n.resDetailBlockedPeriods,
              child: resource.blockedPeriods.isEmpty
                  ? Text(
                      l10n.resDetailNoBlockedPeriods,
                      style: textTheme.bodyMedium,
                    )
                  : Table(
                      columnWidths: const {
                        0: FlexColumnWidth(0.8),
                        1: FlexColumnWidth(1.2),
                        2: FlexColumnWidth(1.2),
                      },
                      border: TableBorder.all(
                        color: Colors.black12,
                      ),
                      children: [
                        _tableHeaderRow(
                          labels: [
                            l10n.resDetailNumberHeader,
                            l10n.resDetailStartDate,
                            l10n.resDetailEndDate,
                          ],
                        ),
                        ...resource.blockedPeriods.asMap().entries.map(
                          (entry) => _tableDataRow(
                            values: [
                              '${entry.key + 1}',
                              _formatDate(entry.value.startDate),
                              _formatDate(entry.value.endDate),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context: context,
              title: l10n.resDetailWeeklySchedule,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  border: TableBorder.all(color: Colors.black12),
                  children: [
                    // Header: Session | Mon | Tue | ... | Sun
                    _tableHeaderRow(
                      labels: [
                        l10n.resDetailDayColumn,
                        ...weeklyRows.map((r) => r.label),
                      ],
                    ),
                    // One row per session slot with times
                    ...List.generate(SessionSlot.defaults.length, (slotIndex) {
                      final slot = SessionSlot.defaults[slotIndex];
                      return _tableDataRow(
                        values: [
                          slot.time,
                          ...weeklyRows.map(
                            (row) => row.sessions[slotIndex] == 1
                                ? l10n.resDetailBlocked
                                : l10n.resDetailNotBlocked,
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: resource.status == ResourceStatus.available
    ? SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            icon: const Icon(Icons.event_available_rounded),
            label: const Text('Reserve this resource'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Theme.of(context).colorScheme.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => ChangeNotifierProvider.value(
                  value: context.read<TeacherClubReservationViewModel>(),
                  child: ReservationFormSheet(
                    resource: resource,
                    onSuccess: () {
                      context.read<NavBarViewModel>().setIndex(2);
                      Navigator.pop(context);
                    },
                  ),
                ),
              );
            },
          ),
        ),
      )
    : null,
    );
    
  }

  Widget _sectionCard({
    required BuildContext context,
    required String title,
    required Widget child,
  }) {
    return SizedBox(
      width: double.infinity,
      child: LeftBorderContainer(
        borderColor: Theme.of(context).colorScheme.primary,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(context, title),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder({double height = 100}) {
    return Container(
      height: height,
      width: double.infinity,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Colors.grey, size: 38),
    );
  }

  Widget _sectionTitle(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium,
    );
  }

  Widget _fieldRow({required String label, required String value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(value),
          ),
        ],
      ),
    );
  }

  TableRow _tableHeaderRow({required List<String> labels}) {
    return TableRow(
      decoration: const BoxDecoration(color: Color(0xFFF5F6FA)),
      children: labels
          .map(
            (label) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          )
          .toList(),
    );
  }

  TableRow _tableDataRow({required List<String> values}) {
    return TableRow(
      children: values
          .map(
            (value) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(value),
            ),
          )
          .toList(),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  List<_DayScheduleRow> _weeklyScheduleRows(AppLocalizations l10n) {
    return [
      _DayScheduleRow(
        label: l10n.dayMonday,
        sessions: resource.weeklySchedule.monday,
      ),
      _DayScheduleRow(
        label: l10n.dayTuesday,
        sessions: resource.weeklySchedule.tuesday,
      ),
      _DayScheduleRow(
        label: l10n.dayWednesday,
        sessions: resource.weeklySchedule.wednesday,
      ),
      _DayScheduleRow(
        label: l10n.dayThursday,
        sessions: resource.weeklySchedule.thursday,
      ),
      _DayScheduleRow(
        label: l10n.dayFriday,
        sessions: resource.weeklySchedule.friday,
      ),
      _DayScheduleRow(
        label: l10n.daySaturday,
        sessions: resource.weeklySchedule.saturday,
      ),
      _DayScheduleRow(
        label: l10n.daySunday,
        sessions: resource.weeklySchedule.sunday,
      ),
    ];
  }

  String _localizedStatus(ResourceStatus status, AppLocalizations l10n) {
    return switch (status) {
      ResourceStatus.available => l10n.statusAvailable,
      ResourceStatus.inUse => l10n.statusInUse,
      ResourceStatus.maintenance => l10n.statusMaintenance,
      ResourceStatus.retired => l10n.statusRetired,
    };
  }

  String _displayValue(Object? value) {
    if (value == null) {
      return '-';
    }
    return value.toString();
  }

  String _formatDate(DateTime date) {
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '${date.year}-$mm-$dd';
  }
}

class _DayScheduleRow {
  final String label;
  final List<int> sessions;

  const _DayScheduleRow({required this.label, required this.sessions});
}
