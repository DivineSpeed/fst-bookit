/**
 * University session schedule.
 * Each session is 1 hour 30 minutes.
 * Times are in 24-hour format { hour, minute }.
 *
 * Adjust the start/end times here if the university schedule changes.
 * The reservation controller uses these to enforce weekly schedule blocks.
 */

const SESSIONS = [
  { index: 0, label: 'Session 1', start: { hour: 8, minute: 30 }, end: { hour: 10, minute: 0 } },
  { index: 1, label: 'Session 2', start: { hour: 10, minute: 10 }, end: { hour: 11, minute: 40 } },
  { index: 2, label: 'Session 3', start: { hour: 11, minute: 50 }, end: { hour: 13, minute: 20 } },
  { index: 3, label: 'Session 4', start: { hour: 14, minute: 30 }, end: { hour: 16, minute: 0 } },
  { index: 4, label: 'Session 5', start: { hour: 16, minute: 10 }, end: { hour: 17, minute: 40 } },
  { index: 5, label: 'Session 6', start: { hour: 17, minute: 50 }, end: { hour: 19, minute: 20 } },
];

// Days of the week (JS Date.getDay(): 0=Sunday … 6=Saturday)
const DAY_NAMES = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];

/**
 * Given a reservation's start and end Date objects and a resource's weeklySchedule,
 * returns the first blocked session that overlaps, or null if none.
 *
 * weeklySchedule shape: { monday: [0,1,0,0,0,0], tuesday: [0,0,0,0,0,0], ... }
 *   0 = available, 1 = blocked
 */
export function findBlockedSession(start, end, weeklySchedule) {
  if (!weeklySchedule || typeof weeklySchedule !== 'object') return null;

  // Collect all calendar dates the reservation spans
  const dates = [];
  const current = new Date(start);
  current.setHours(0, 0, 0, 0);
  const endDay = new Date(end);
  endDay.setHours(0, 0, 0, 0);

  while (current <= endDay) {
    dates.push(new Date(current));
    current.setDate(current.getDate() + 1);
  }

  for (const date of dates) {
    const dayName = DAY_NAMES[date.getDay()];
    const daySchedule = weeklySchedule[dayName];
    if (!daySchedule || !Array.isArray(daySchedule)) continue;

    for (let i = 0; i < SESSIONS.length && i < daySchedule.length; i++) {
      if (daySchedule[i] !== 1) continue; // not blocked

      const session = SESSIONS[i];

      // Build absolute Date objects for this session on this calendar date
      const sessionStart = new Date(date);
      sessionStart.setHours(session.start.hour, session.start.minute, 0, 0);

      const sessionEnd = new Date(date);
      sessionEnd.setHours(session.end.hour, session.end.minute, 0, 0);

      // Check overlap: reservation [start, end) vs session [sessionStart, sessionEnd)
      if (start < sessionEnd && end > sessionStart) {
        return { dayName, session: session.label, sessionStart, sessionEnd };
      }
    }
  }

  return null;
}

export { SESSIONS, DAY_NAMES };
export default SESSIONS;
