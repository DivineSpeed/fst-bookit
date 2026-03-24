import IssueReport from '../models/issueReport.js';
import Resource from '../models/resource.js';
import Notification from '../models/notification.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';
import { uploadMultipleToCloudinary } from '../middlewares/upload.js';
import { deleteCloudinaryImage } from '../utils/helpers.js';
import { sendPushNotification } from '../services/onesignalService.js';

// ─── Teacher / Club endpoints ───────────────────────────────────────

/**
 * POST /api/issues
 * Teacher or Club reports an issue with a resource.
 * Accepts multipart/form-data with optional 'images' field (up to 5 photos).
 */
export const createIssueReport = asyncHandler(async (req, res) => {
  const { resource, type, description } = req.body;

  if (!resource || !type || !description) {
    throw new ApiError(400, 'resource, type, and description are required');
  }

  // Verify the resource exists
  const resourceDoc = await Resource.findById(resource);
  if (!resourceDoc) throw new ApiError(404, 'Resource not found');

  // Upload images to Cloudinary if provided
  let imageUrls = [];
  if (req.files?.length) {
    imageUrls = await uploadMultipleToCloudinary(req.files, 'fst-bookit/issues');
  }

  const report = await IssueReport.create({
    reportedBy: req.user._id,
    resource,
    type,
    description,
    images: imageUrls,
  });

  await report.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'reportedBy', select: 'name email role' },
  ]);

  res.status(201).json({ success: true, data: report });
});

/**
 * GET /api/issues/my
 * Teacher or Club gets their own issue reports.
 */
export const getMyIssueReports = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(
    IssueReport.find({ reportedBy: req.user._id }),
    req.query
  )
    .filter()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate([
    { path: 'resource', select: 'name resourceType location' },
  ]);

  // Manual pagination count (same pattern as reservations — scoped to user)
  const totalDocs = await IssueReport.countDocuments({ reportedBy: req.user._id });
  const limit = parseInt(req.query.limit, 10) || 10;
  const page = parseInt(req.query.page, 10) || 1;
  const totalPages = Math.ceil(totalDocs / limit);

  res.json({ success: true, data, pagination: { page, limit, totalDocs, totalPages } });
});

// ─── Admin endpoints ────────────────────────────────────────────────

/**
 * GET /api/issues
 * Admin gets all issue reports with filters, sorting, pagination.
 *
 * Useful filters:
 *   ?status=open
 *   ?type=damage
 *   ?resource=<resourceId>
 */
export const getAllIssueReports = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(IssueReport.find(), req.query)
    .filter()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'reportedBy', select: 'name email role' },
  ]);
  const pagination = await features.getPaginationInfo(IssueReport);

  res.json({ success: true, data, pagination });
});

/**
 * GET /api/issues/:id
 * Any authenticated user can view an issue report (owner or admin).
 */
export const getIssueReportById = asyncHandler(async (req, res) => {
  const report = await IssueReport.findById(req.params.id).populate([
    { path: 'resource', populate: { path: 'resourceType', select: 'name icon' } },
    { path: 'reportedBy', select: 'name email role' },
  ]);

  if (!report) throw new ApiError(404, 'Issue report not found');

  // Only the reporter or an admin can view
  const isOwner = report.reportedBy._id.toString() === req.user._id.toString();
  const isAdmin = req.user.role === 'admin';
  if (!isOwner && !isAdmin) {
    throw new ApiError(403, 'Insufficient permissions');
  }

  res.json({ success: true, data: report });
});

/**
 * PATCH /api/issues/:id/status
 * Admin updates the status of an issue report.
 */
export const updateIssueStatus = asyncHandler(async (req, res) => {
  const { status } = req.body;

  if (!status) throw new ApiError(400, 'status is required');

  const validStatuses = ['open', 'in_progress', 'resolved', 'dismissed'];
  if (!validStatuses.includes(status)) {
    throw new ApiError(400, `status must be one of: ${validStatuses.join(', ')}`);
  }

  const report = await IssueReport.findById(req.params.id).populate([
    { path: 'resource', select: 'name location' },
    { path: 'reportedBy' },
  ]);
  if (!report) throw new ApiError(404, 'Issue report not found');

  const oldStatus = report.status;
  report.status = status;
  await report.save();

  // Notify the reporter of the status change
  const statusLabels = {
    open: 'Reopened 🔄',
    in_progress: 'In Progress 🔧',
    resolved: 'Resolved ✅',
    dismissed: 'Dismissed ❌',
  };

  const resourceName = report.resource?.name || 'Resource';
  const notifTitle = `Issue ${statusLabels[status]}`;
  const notifMessage = `Your issue report for "${resourceName}" has been updated: ${oldStatus} → ${status}.`;

  await Notification.create({
    user: report.reportedBy._id,
    title: notifTitle,
    message: notifMessage,
    type: 'issue_update',
  });

  await sendPushNotification(
    report.reportedBy.onesignalPlayerId,
    notifTitle,
    notifMessage,
    { issueId: report._id.toString(), type: 'issue_update' }
  );

  await report.populate([
    { path: 'resource', select: 'name resourceType location' },
    { path: 'reportedBy', select: 'name email role' },
  ]);

  res.json({ success: true, data: report });
});

/**
 * DELETE /api/issues/:id
 * Admin deletes an issue report and its Cloudinary images.
 */
export const deleteIssueReport = asyncHandler(async (req, res) => {
  const report = await IssueReport.findById(req.params.id);
  if (!report) throw new ApiError(404, 'Issue report not found');

  // Delete all Cloudinary images
  for (const imageUrl of report.images) {
    await deleteCloudinaryImage(imageUrl);
  }

  await report.deleteOne();

  res.json({ success: true, message: 'Issue report deleted successfully' });
});
