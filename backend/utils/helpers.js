import cloudinary from '../config/cloudinary.js';
import ApiError from './ApiError.js';

/**
 * Safely parses a JSON string.
 * Returns {} if falsy, returns value as-is if not a string, throws ApiError if invalid JSON.
 *
 * Usage:
 *   const parsed = safeParseJSON(req.body.customFieldValues);
 */
export const safeParseJSON = (value) => {
  if (!value) return {};
  if (typeof value !== 'string') return value;
  try {
    return JSON.parse(value);
  } catch {
    throw new ApiError(400, 'Invalid JSON format');
  }
};

/**
 * Extracts the Cloudinary public_id from a URL and deletes the image.
 * Silently fails — image deletion should never block the main operation.
 *
 * Usage:
 *   await deleteCloudinaryImage(resource.image);
 */
export const deleteCloudinaryImage = async (imageUrl) => {
  try {
    // URL format: https://res.cloudinary.com/<cloud>/image/upload/v123/folder/filename.ext
    const parts = imageUrl.split('/upload/');
    if (parts.length < 2) return;

    // Remove version prefix (v123/) and file extension
    const pathAfterUpload = parts[1].replace(/^v\d+\//, '');
    const publicId = pathAfterUpload.replace(/\.[^.]+$/, '');

    await cloudinary.uploader.destroy(publicId);
  } catch (error) {
    console.error('Failed to delete Cloudinary image:', error.message);
  }
};
