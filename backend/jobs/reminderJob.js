/**
 * Reservation Reminder Cron Job
 *
 * Runs every 15 minutes and checks for approved reservations:
 *   - Starting within the next 24 hours → sends a "tomorrow" reminder
 *   - Starting within the next 1 hour   → sends a "starting soon" reminder
 *
 * Each reminder is sent only once (tracked by reminded24h / reminded1h flags).
 */

import cron from 'node-cron';
import Reservation from '../models/reservation.js';
import Notification from '../models/notification.js';
import { sendPushNotification } from '../services/onesignalService.js';

/**
 * Send a reminder notification (in-app + push).
 */
async function sendReminder(reservation, title, message, user) {
  // In-app notification
  await Notification.create({
    user: user._id,
    title,
    message,
    type: 'reminder',
    relatedReservation: reservation._id,
  });

  // Push notification
  await sendPushNotification(
    user.onesignalPlayerId,
    title,
    message,
    { reservationId: reservation._id.toString(), type: 'reminder' }
  );
}

/**
 * Check for reservations needing reminders and send them.
 */
async function checkReminders() {
  const now = new Date();

  // ─── 24-hour reminders ────────────────────────────────────────────
  const in24h = new Date(now.getTime() + 24 * 60 * 60 * 1000);

  const due24h = await Reservation.find({
    status: 'approved',
    reminded24h: false,
    startTime: { $gt: now, $lte: in24h },
  }).populate([
    { path: 'resource', select: 'name location' },
    { path: 'user' },
  ]);

  for (const r of due24h) {
    const resourceName = r.resource?.name || 'Resource';
    const startFormatted = r.startTime.toLocaleString('en-US', { dateStyle: 'medium', timeStyle: 'short' });

    await sendReminder(
      r,
      '📅 Reservation Tomorrow',
      `Your reservation for "${resourceName}" is tomorrow at ${startFormatted}.`,
      r.user
    );

    r.reminded24h = true;
    await r.save();
  }

  // ─── 1-hour reminders ─────────────────────────────────────────────
  const in1h = new Date(now.getTime() + 60 * 60 * 1000);

  const due1h = await Reservation.find({
    status: 'approved',
    reminded1h: false,
    startTime: { $gt: now, $lte: in1h },
  }).populate([
    { path: 'resource', select: 'name location' },
    { path: 'user' },
  ]);

  for (const r of due1h) {
    const resourceName = r.resource?.name || 'Resource';

    await sendReminder(
      r,
      '⏰ Reservation Starting Soon',
      `Your reservation for "${resourceName}" starts in less than 1 hour!`,
      r.user
    );

    r.reminded1h = true;
    await r.save();
  }

  const total = due24h.length + due1h.length;
  if (total > 0) {
    console.log(`Reminder job: sent ${due24h.length} 24h reminders, ${due1h.length} 1h reminders`);
  }
}

/**
 * Start the reminder cron job.
 * Schedule: every 15 minutes (at :00, :15, :30, :45).
 */
export function startReminderJob() {
  cron.schedule('*/15 * * * *', async () => {
    try {
      await checkReminders();
    } catch (error) {
      console.error('Reminder job error:', error.message);
    }
  });

  console.log('Reminder cron job started (every 15 minutes)');
}
