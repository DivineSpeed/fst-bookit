import Reservation from '../models/reservation.js';
import Resource from '../models/resource.js';
import Notification from '../models/notification.js';
import Student from '../models/student.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';
import { sendPushNotification } from '../services/onesignalService.js';
import { sendBulkEmail, buildReservationEmailHtml } from '../services/emailService.js';
import { findBlockedSession } from '../config/sessions.js';

// ─── Teacher / Club endpoints ───────────────────────────────────────

/**
 * POST /api/reservations
 * Teacher or Club creates a new reservation (status = pending).
 * Checks for time-slot overlap before creation.
 */
export const createReservation = asyncHandler(async (req, res) => {
  const { resource, startTime, endTime, purpose, isRecurring, section, club } = req.body;

  if (!resource || !startTime || !endTime) {
    throw new ApiError(400, 'resource, startTime, and endTime are required');
  }

  const start = new Date(startTime);
  const end = new Date(endTime);

  if (end <= start) {
    throw new ApiError(400, 'endTime must be after startTime');
  }

  // ── Issue 2 fix: Time boundary validations ──
  const now = new Date();

  const gracePeriodMs = 60 * 1000; // 1 minute grace for clock skew
  if (start < new Date(now.getTime() - gracePeriodMs)) {
    throw new ApiError(400, 'Cannot create reservations in the past');
  }

  // Max 30 days in the future
  const maxFuture = new Date();
  maxFuture.setDate(maxFuture.getDate() + 30);
  if (start > maxFuture) {
    throw new ApiError(400, 'Reservations cannot be more than 30 days in advance');
  }

  // Max 8 hours per reservation
  const durationHours = (end - start) / (1000 * 60 * 60);
  if (durationHours > 8) {
    throw new ApiError(400, 'Reservation duration cannot exceed 8 hours');
  }

  // Verify resource exists
  const resourceDoc = await Resource.findById(resource);
  if (!resourceDoc) throw new ApiError(404, 'Resource not found');

  // ── Issue 3 fix: Check resource availability ──
  if (resourceDoc.status !== 'available') {
    throw new ApiError(400, `Resource is currently "${resourceDoc.status}" and cannot be reserved`);
  }

  // Check if the requested time falls within a blocked period
  const blocked = resourceDoc.blockedPeriods?.find(
    (bp) => new Date(bp.startDate) < end && new Date(bp.endDate) > start
  );
  if (blocked) {
    throw new ApiError(
      409,
      `Resource is blocked from ${blocked.startDate.toISOString()} to ${blocked.endDate.toISOString()}`
    );
  }

  // Check if the requested time overlaps a blocked session in the weekly schedule
  const blockedSession = findBlockedSession(start, end, resourceDoc.weeklySchedule);
  if (blockedSession) {
    throw new ApiError(
      409,
      `Resource is blocked on ${blockedSession.dayName} during ${blockedSession.session}`
    );
  }

  // ── Issue 1 fix: Only block on approved reservations (admin picks between pending) ──
  const overlap = await Reservation.findOne({
    resource,
    status: 'approved',
    startTime: { $lt: end },
    endTime: { $gt: start },
  });

  if (overlap) {
    throw new ApiError(
      409,
      'Time slot conflict: an approved reservation already exists for this resource during the requested time'
    );
  }

  const reservation = await Reservation.create({
    user: req.user._id,
    resource,
    startTime: start,
    endTime: end,
    purpose,
    isRecurring: isRecurring || false,
    section: section || null,
    club: club || null,
  });

  await reservation.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'user', select: 'name email role' },
  ]);

  res.status(201).json({ success: true, data: reservation });
});

/**
 * GET /api/reservations/my
 * Teacher or Club gets their own reservations.
 */
export const getMyReservations = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(
    Reservation.find({ user: req.user._id }),
    req.query
  )
    .filter()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate([
    { path: 'resource', select: 'name resourceType location' },
  ]);

  const pagination = await features.getPaginationInfo(Reservation, { user: req.user._id });

  res.json({ success: true, data, pagination });
});

/**
 * PATCH /api/reservations/:id/cancel
 * Teacher or Club cancels their own pending reservation.
 */
export const cancelReservation = asyncHandler(async (req, res) => {
  const reservation = await Reservation.findById(req.params.id);
  if (!reservation) throw new ApiError(404, 'Reservation not found');

  // Only the owner can cancel
  if (reservation.user.toString() !== req.user._id.toString()) {
    throw new ApiError(403, 'You can only cancel your own reservations');
  }

  // ── Issue 4 fix: Allow cancelling both pending and approved reservations ──
  if (!['pending', 'approved'].includes(reservation.status)) {
    throw new ApiError(400, 'Only pending or approved reservations can be cancelled');
  }

  reservation.status = 'cancelled';
  await reservation.save();

  res.json({ success: true, data: reservation });
});

// ─── Admin endpoints ────────────────────────────────────────────────

/**
 * GET /api/reservations
 * Admin gets all reservations with filters, sorting, pagination.
 */
export const getAllReservations = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(Reservation.find(), req.query)
    .filter()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'user', select: 'name email role' },
  ]);
  const pagination = await features.getPaginationInfo(Reservation);

  res.json({ success: true, data, pagination });
});

/**
 * GET /api/reservations/:id
 * Any authenticated user can view a reservation (owner or admin).
 */
export const getReservationById = asyncHandler(async (req, res) => {
  const reservation = await Reservation.findById(req.params.id).populate([
    { path: 'resource', populate: { path: 'resourceType', select: 'name icon' } },
    { path: 'user', select: 'name email role' },
  ]);

  if (!reservation) throw new ApiError(404, 'Reservation not found');

  // Only the owner or an admin can view
  const isOwner = reservation.user._id.toString() === req.user._id.toString();
  const isAdmin = req.user.role === 'admin';
  if (!isOwner && !isAdmin) {
    throw new ApiError(403, 'Insufficient permissions');
  }

  res.json({ success: true, data: reservation });
});

/**
 * PATCH /api/reservations/:id/approve
 * Admin approves a pending reservation.
 * - Saves an in-app notification
 * - Sends a OneSignal push notification to the requester
 * - If the resource is a room and section/club is set, emails students
 */
export const approveReservation = asyncHandler(async (req, res) => {
  const reservation = await Reservation.findById(req.params.id).populate([
    { path: 'resource', populate: { path: 'resourceType', select: 'name' } },
    { path: 'user' },
  ]);

  if (!reservation) throw new ApiError(404, 'Reservation not found');

  if (reservation.status !== 'pending') {
    throw new ApiError(400, 'Only pending reservations can be approved');
  }

  const { adminNote } = req.body;

  // Pre-approval overlap check: ensure no other approved reservation exists for the same slot
  const existingApproved = await Reservation.findOne({
    resource: reservation.resource._id,
    status: 'approved',
    _id: { $ne: reservation._id },
    startTime: { $lt: reservation.endTime },
    endTime: { $gt: reservation.startTime },
  });
  if (existingApproved) {
    throw new ApiError(409, 'An approved reservation already exists for this time slot');
  }

  // Update reservation status
  reservation.status = 'approved';
  reservation.adminNote = adminNote || null;
  await reservation.save();

  // ── Issue 1 fix: Auto-reject competing pending reservations for same time slot ──
  const competing = await Reservation.find({
    resource: reservation.resource._id,
    status: 'pending',
    _id: { $ne: reservation._id },
    startTime: { $lt: reservation.endTime },
    endTime: { $gt: reservation.startTime },
  }).populate('user');

  for (const r of competing) {
    r.status = 'rejected';
    r.adminNote = 'Auto-rejected: another reservation was approved for this time slot';
    await r.save();

    // Notify each auto-rejected user
    await Notification.create({
      user: r.user._id,
      title: 'Reservation Rejected ❌',
      message: 'Your reservation was auto-rejected because another was approved for the same time slot.',
      type: 'reservation_rejected',
      relatedReservation: r._id,
    });

    if (r.user?.onesignalPlayerId) {
      await sendPushNotification(
        r.user.onesignalPlayerId,
        'Reservation Rejected ❌',
        'Your reservation was auto-rejected because another was approved for the same time slot.',
        { reservationId: r._id.toString(), type: 'reservation_rejected' }
      );
    }
  }

  const resourceName = reservation.resource?.name || 'Resource';
  const notifTitle = 'Reservation Approved ✅';
  const notifMessage = `Your reservation for "${resourceName}" has been approved.`;

  // 1. Save in-app notification
  await Notification.create({
    user: reservation.user._id,
    title: notifTitle,
    message: notifMessage,
    type: 'reservation_confirmed',
    relatedReservation: reservation._id,
  });

  // 2. Send OneSignal push notification
  await sendPushNotification(
    reservation.user.onesignalPlayerId,
    notifTitle,
    notifMessage,
    { reservationId: reservation._id.toString(), type: 'reservation_confirmed' }
  );

  // 3. If it's a room reservation with section/club → email students
  const resourceTypeName = reservation.resource?.resourceType?.name?.toLowerCase();
  if (resourceTypeName === 'room') {
    await notifyStudentsOfRoomReservation(reservation);
  }

  await reservation.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'user', select: 'name email role' },
  ]);

  res.json({ success: true, data: reservation });
});

/**
 * PATCH /api/reservations/:id/reject
 * Admin rejects a pending reservation.
 * - Saves an in-app notification
 * - Sends a OneSignal push notification to the requester
 */
export const rejectReservation = asyncHandler(async (req, res) => {
  const reservation = await Reservation.findById(req.params.id).populate('user resource');

  if (!reservation) throw new ApiError(404, 'Reservation not found');

  if (reservation.status !== 'pending') {
    throw new ApiError(400, 'Only pending reservations can be rejected');
  }

  const { adminNote } = req.body;

  if (!adminNote) {
    throw new ApiError(400, 'adminNote (reason for rejection) is required');
  }

  // Update reservation status
  reservation.status = 'rejected';
  reservation.adminNote = adminNote;
  await reservation.save();

  const resourceName = reservation.resource?.name || 'Resource';
  const notifTitle = 'Reservation Rejected ❌';
  const notifMessage = `Your reservation for "${resourceName}" has been rejected. Reason: ${adminNote}`;

  // 1. Save in-app notification
  await Notification.create({
    user: reservation.user._id,
    title: notifTitle,
    message: notifMessage,
    type: 'reservation_rejected',
    relatedReservation: reservation._id,
  });

  // 2. Send OneSignal push notification
  await sendPushNotification(
    reservation.user.onesignalPlayerId,
    notifTitle,
    notifMessage,
    { reservationId: reservation._id.toString(), type: 'reservation_rejected' }
  );

  await reservation.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'user', select: 'name email role' },
  ]);

  res.json({ success: true, data: reservation });
});

// ─── Helpers ────────────────────────────────────────────────────────

/**
 * Finds students by section or club and sends them an email
 * about the approved room reservation.
 */
async function notifyStudentsOfRoomReservation(reservation) {
  try {
    // ── Issue 5 fix: Use OR logic so both section AND club students get notified ──
    const conditions = [];
    if (reservation.section) conditions.push({ section: reservation.section });
    if (reservation.club) conditions.push({ club: reservation.club });

    // If neither section nor club is set, nothing to do
    if (conditions.length === 0) return;

    const query = conditions.length === 1 ? conditions[0] : { $or: conditions };
    const students = await Student.find(query).select('email');
    const emails = students.map((s) => s.email).filter(Boolean);

    if (emails.length === 0) {
      console.log('No students found for notification');
      return;
    }

    const subject = `📚 Room Reserved: ${reservation.resource?.name || 'Room'}`;
    const html = buildReservationEmailHtml({
      resourceName: reservation.resource?.name || 'Room',
      reservedBy: reservation.user?.name || 'Unknown',
      purpose: reservation.purpose,
      startTime: reservation.startTime,
      endTime: reservation.endTime,
      section: reservation.section,
      club: reservation.club,
    });

    await sendBulkEmail(emails, subject, html);
    console.log(`Room reservation email sent to ${emails.length} students`);
  } catch (error) {
    // Student notification failures should never block admin actions
    console.error('Failed to notify students:', error.message);
  }
}
