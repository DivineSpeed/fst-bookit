import Notification from '../models/notification.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';

/**
 * GET /api/notifications
 * Get the current user's notifications (paginated, newest first).
 */
export const getMyNotifications = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(
    Notification.find({ user: req.user._id }),
    req.query
  )
    .filter()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate({
    path: 'relatedReservation',
    select: 'resource startTime endTime status',
    populate: { path: 'resource', select: 'name' },
  });

  // Manual pagination — scoped to user's notifications only
  const totalDocs = await Notification.countDocuments({ user: req.user._id });
  const limit = parseInt(req.query.limit, 10) || 10;
  const page = parseInt(req.query.page, 10) || 1;
  const totalPages = Math.ceil(totalDocs / limit);

  // Also return unread count for badge display
  const unreadCount = await Notification.countDocuments({
    user: req.user._id,
    isRead: false,
  });

  res.json({ success: true, data, pagination: { page, limit, totalDocs, totalPages }, unreadCount });
});

/**
 * PATCH /api/notifications/:id/read
 * Mark a single notification as read.
 */
export const markAsRead = asyncHandler(async (req, res) => {
  const notification = await Notification.findById(req.params.id);

  if (!notification) throw new ApiError(404, 'Notification not found');

  // Only the owner can mark their notification
  if (notification.user.toString() !== req.user._id.toString()) {
    throw new ApiError(403, 'Insufficient permissions');
  }

  notification.isRead = true;
  await notification.save();

  res.json({ success: true, data: notification });
});

/**
 * PATCH /api/notifications/read-all
 * Mark all of the current user's notifications as read.
 */
export const markAllAsRead = asyncHandler(async (req, res) => {
  await Notification.updateMany(
    { user: req.user._id, isRead: false },
    { isRead: true }
  );

  res.json({ success: true, message: 'All notifications marked as read' });
});
