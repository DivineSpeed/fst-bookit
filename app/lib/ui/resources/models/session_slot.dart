/// Represents a single session time slot in the weekly timetable.
class SessionSlot {
  const SessionSlot({
    required this.index,
    required this.label,
    required this.time,
  });

  final int index;
  final String label;
  final String time;

  /// The 6 standard session slots used across the app.
  static const List<SessionSlot> defaults = [
    SessionSlot(index: 0, label: 'Session 1', time: '08:30 - 10:00'),
    SessionSlot(index: 1, label: 'Session 2', time: '10:10 - 11:40'),
    SessionSlot(index: 2, label: 'Session 3', time: '11:50 - 13:20'),
    SessionSlot(index: 3, label: 'Session 4', time: '14:30 - 16:00'),
    SessionSlot(index: 4, label: 'Session 5', time: '16:10 - 17:40'),
    SessionSlot(index: 5, label: 'Session 6', time: '17:50 - 19:20'),
  ];
}
