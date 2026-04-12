import ResourceType from '../models/resourceType.js';
import Resource from '../models/resource.js';
import Reservation from '../models/reservation.js';
import IssueReport from '../models/issueReport.js';
import Notification from '../models/notification.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';

/**
 * POST /api/resource-types
 * Admin creates a new resource type (e.g. "Room", "Projector")
 */
export const createResourceType = asyncHandler(async (req, res) => {
  const { name, description, icon, customFields } = req.body;

  if (!name) throw new ApiError(400, 'Name is required');

  const resourceType = await ResourceType.create({
    name,
    description,
    icon,
    customFields,
  });

  res.status(201).json({ success: true, data: resourceType });
});

/**
 * GET /api/resource-types
 * Get all resource types (any authenticated user)
 */
export const getAllResourceTypes = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(ResourceType.find(), req.query)
    .filter()
    .search()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query;
  const pagination = await features.getPaginationInfo(ResourceType);

  res.json({ success: true, data, pagination });
});

/**
 * GET /api/resource-types/:id
 * Get a single resource type by ID
 */
export const getResourceTypeById = asyncHandler(async (req, res) => {
  const resourceType = await ResourceType.findById(req.params.id);

  if (!resourceType) throw new ApiError(404, 'Resource type not found');

  res.json({ success: true, data: resourceType });
});

/**
 * PUT /api/resource-types/:id
 * Admin updates a resource type
 * Blocked if any resources currently reference this type.
 */
export const updateResourceType = asyncHandler(async (req, res) => {
  const { name, description, icon, customFields } = req.body;

  const existing = await ResourceType.findById(req.params.id);
  if (!existing) throw new ApiError(404, 'Resource type not found');

  // Block edits when resources reference this type
  const dependentCount = await Resource.countDocuments({ resourceType: req.params.id });
  if (dependentCount > 0) {
    throw new ApiError(
      409,
      `Cannot edit: ${dependentCount} resource(s) currently use this type. Remove or reassign them first.`
    );
  }

  const resourceType = await ResourceType.findByIdAndUpdate(
    req.params.id,
    { name, description, icon, customFields },
    { new: true, runValidators: true }
  );

  res.json({ success: true, data: resourceType });
});

/**
 * DELETE /api/resource-types/:id
 * Admin deletes a resource type.
 * Without ?force=true  → blocked if resources exist (409).
 * With    ?force=true  → cascade-deletes all related data.
 */
export const deleteResourceType = asyncHandler(async (req, res) => {
  const resourceType = await ResourceType.findById(req.params.id);
  if (!resourceType) throw new ApiError(404, 'Resource type not found');

  const dependentCount = await Resource.countDocuments({ resourceType: req.params.id });

  /* ── Default behaviour: block if resources exist ── */
  if (dependentCount > 0 && req.query.force !== 'true') {
    throw new ApiError(
      409,
      `Cannot delete: ${dependentCount} resource(s) still use this type. ` +
        'Reassign or delete them first, or use ?force=true to cascade-delete everything.'
    );
  }

  /* ── Cascade delete (force=true) ── */
  let deletedCounts = null;

  if (dependentCount > 0) {
    // 1. Collect IDs for cascade
    const resourceIds = await Resource.find({ resourceType: req.params.id }).distinct('_id');
    const reservationIds = await Reservation.find({ resource: { $in: resourceIds } }).distinct('_id');

    // 2. Delete in dependency order (children first)
    const notifResult = await Notification.deleteMany({ relatedReservation: { $in: reservationIds } });
    const issueResult = await IssueReport.deleteMany({ resource: { $in: resourceIds } });
    const resrvResult = await Reservation.deleteMany({ resource: { $in: resourceIds } });
    const resrcResult = await Resource.deleteMany({ resourceType: req.params.id });

    deletedCounts = {
      resources: resrcResult.deletedCount,
      reservations: resrvResult.deletedCount,
      issueReports: issueResult.deletedCount,
      notifications: notifResult.deletedCount,
    };
  }

  // 3. Delete the type itself
  await resourceType.deleteOne();

  res.json({
    success: true,
    message: deletedCounts
      ? 'Resource type and all related data deleted successfully'
      : 'Resource type deleted successfully',
    ...(deletedCounts && { deletedCounts }),
  });
});
