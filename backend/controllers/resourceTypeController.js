import ResourceType from '../models/resourceType.js';
import Resource from '../models/resource.js';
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
 */
export const updateResourceType = asyncHandler(async (req, res) => {
  const { name, description, icon, customFields } = req.body;

  const resourceType = await ResourceType.findByIdAndUpdate(
    req.params.id,
    { name, description, icon, customFields },
    { new: true, runValidators: true }
  );

  if (!resourceType) throw new ApiError(404, 'Resource type not found');

  res.json({ success: true, data: resourceType });
});

/**
 * DELETE /api/resource-types/:id
 * Admin deletes a resource type
 */
export const deleteResourceType = asyncHandler(async (req, res) => {
  const resourceType = await ResourceType.findById(req.params.id);
  if (!resourceType) throw new ApiError(404, 'Resource type not found');

  // Prevent deletion if any resources still reference this type
  const dependentCount = await Resource.countDocuments({ resourceType: req.params.id });
  if (dependentCount > 0) {
    throw new ApiError(
      409,
      `Cannot delete: ${dependentCount} resource(s) still use this type. Reassign or delete them first.`
    );
  }

  await resourceType.deleteOne();

  res.json({ success: true, message: 'Resource type deleted successfully' });
});
