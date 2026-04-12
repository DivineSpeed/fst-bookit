import Resource from '../models/resource.js';
import ResourceType from '../models/resourceType.js';
import Reservation from '../models/reservation.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';
import { uploadToCloudinary } from '../middlewares/upload.js';
import { safeParseJSON, deleteCloudinaryImage } from '../utils/helpers.js';

/**
 * POST /api/resources
 * Admin creates a new resource (e.g. "Room B201", "Projector #3")
 * Accepts multipart/form-data with an optional 'image' field
 */
export const createResource = asyncHandler(async (req, res) => {
  const { name, resourceType, status, customFieldValues, location, blockedPeriods, weeklySchedule } = req.body;

  if (!name || !resourceType) {
    throw new ApiError(400, 'Name and resourceType are required');
  }

  // Verify the resource type exists
  const type = await ResourceType.findById(resourceType);
  if (!type) throw new ApiError(404, 'Resource type not found');

  // Parse custom field values (arrives as JSON string from form-data)
  const parsedValues = safeParseJSON(customFieldValues);

  // Always validate against the type's definition (catches missing required fields)
  validateCustomFields(type.customFields, parsedValues);

  // Upload image to Cloudinary if provided
  let imageUrl = null;
  if (req.file) {
    imageUrl = await uploadToCloudinary(req.file.buffer, 'fst-bookit/resources');
  }

  // Parse blockedPeriods & weeklySchedule (arrive as JSON strings from form-data)
  const parsedBlockedPeriods = safeParseJSON(blockedPeriods);
  const parsedWeeklySchedule = safeParseJSON(weeklySchedule);

  const resource = await Resource.create({
    name,
    resourceType,
    status,
    customFieldValues: parsedValues,
    location,
    image: imageUrl,
    ...(parsedBlockedPeriods && { blockedPeriods: parsedBlockedPeriods }),
    ...(parsedWeeklySchedule && { weeklySchedule: parsedWeeklySchedule }),
  });

  // Populate the resourceType for the response
  await resource.populate('resourceType');

  res.status(201).json({ success: true, data: resource });
});

/**
 * GET /api/resources
 * Get all resources with filtering, sorting, pagination.
 * Populates the resourceType reference.
 *
 * Extra filters:
 *   ?resourceType=<typeId>  → filter by type
 *   ?status=available       → filter by status
 */
export const getAllResources = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(Resource.find(), req.query)
    .filter()
    .search()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query.populate('resourceType', 'name icon');
  const pagination = await features.getPaginationInfo(Resource);

  res.json({ success: true, data, pagination });
});

/**
 * GET /api/resources/:id
 * Get a single resource by ID with its type populated
 */
export const getResourceById = asyncHandler(async (req, res) => {
  const resource = await Resource.findById(req.params.id).populate('resourceType');

  if (!resource) throw new ApiError(404, 'Resource not found');

  res.json({ success: true, data: resource });
});

/**
 * PUT /api/resources/:id
 * Admin updates a resource. Can update fields and/or replace the image.
 */
export const updateResource = asyncHandler(async (req, res) => {
  const resource = await Resource.findById(req.params.id);
  if (!resource) throw new ApiError(404, 'Resource not found');

  const { name, resourceType, status, customFieldValues, location, blockedPeriods, weeklySchedule } = req.body;

  // If changing the resource type, validate the new type exists
  if (resourceType && resourceType !== resource.resourceType.toString()) {
    const type = await ResourceType.findById(resourceType);
    if (!type) throw new ApiError(404, 'Resource type not found');
  }

  // If custom fields are provided, parse and validate them
  if (customFieldValues) {
    const parsedValues = safeParseJSON(customFieldValues);
    const typeId = resourceType || resource.resourceType;
    const type = await ResourceType.findById(typeId);
    if (!type) throw new ApiError(404, 'Associated resource type not found');
    validateCustomFields(type.customFields, parsedValues);
    resource.customFieldValues = parsedValues;
  }

  // Handle image replacement
  if (req.file) {
    // Delete old image from Cloudinary if it exists
    if (resource.image) {
      await deleteCloudinaryImage(resource.image);
    }
    resource.image = await uploadToCloudinary(req.file.buffer, 'fst-bookit/resources');
  }

  // Update fields
  if (name) resource.name = name;
  if (resourceType) resource.resourceType = resourceType;
  if (status) resource.status = status;
  if (location !== undefined) resource.location = location;
  if (blockedPeriods !== undefined) {
    resource.blockedPeriods = safeParseJSON(blockedPeriods) || blockedPeriods;
  }
  if (weeklySchedule !== undefined) {
    resource.weeklySchedule = safeParseJSON(weeklySchedule) || weeklySchedule;
  }

  await resource.save();
  await resource.populate('resourceType');

  res.json({ success: true, data: resource });
});

/**
 * DELETE /api/resources/:id
 * Admin deletes a resource and its Cloudinary image
 */
export const deleteResource = asyncHandler(async (req, res) => {
  const resource = await Resource.findById(req.params.id);
  if (!resource) throw new ApiError(404, 'Resource not found');

  // Prevent deletion if active reservations exist for this resource
  const activeCount = await Reservation.countDocuments({
    resource: req.params.id,
    status: { $in: ['pending', 'approved'] },
  });
  if (activeCount > 0) {
    throw new ApiError(
      409,
      `Cannot delete: ${activeCount} active reservation(s) exist for this resource. Cancel or complete them first.`
    );
  }

  // Delete image from Cloudinary if it exists
  if (resource.image) {
    await deleteCloudinaryImage(resource.image);
  }

  await resource.deleteOne();

  res.json({ success: true, message: 'Resource deleted successfully' });
});

// ─── Resource-specific helpers ──────────────────────────────────────

/**
 * Validates customFieldValues against a ResourceType's customFields definition.
 * Checks that required fields are present and types match.
 */
function validateCustomFields(customFields, values) {
  for (const field of customFields) {
    const value = values[field.fieldName];

    // Check required fields
    if (field.required && (value === undefined || value === null || value === '')) {
      throw new ApiError(400, `Custom field '${field.label}' is required`);
    }

    // Skip validation if value is not provided and not required
    if (value === undefined || value === null) continue;

    // Type checking
    switch (field.fieldType) {
      case 'number':
        if (typeof value !== 'number' && isNaN(Number(value))) {
          throw new ApiError(400, `'${field.label}' must be a number`);
        }
        break;
      case 'boolean':
        if (typeof value !== 'boolean' && value !== 'true' && value !== 'false') {
          throw new ApiError(400, `'${field.label}' must be a boolean`);
        }
        break;
      case 'enum':
        if (!field.enumValues.includes(value)) {
          throw new ApiError(400, `'${field.label}' must be one of: ${field.enumValues.join(', ')}`);
        }
        break;
      case 'string':
        if (typeof value !== 'string') {
          throw new ApiError(400, `'${field.label}' must be a string`);
        }
        break;
    }
  }
}
