import multer from 'multer';
import cloudinary from '../config/cloudinary.js';
import ApiError from '../utils/ApiError.js';

/**
 * Multer configured with memory storage.
 * Files are kept in memory as Buffers, then uploaded to Cloudinary.
 * This avoids writing temp files to disk.
 */
const storage = multer.memoryStorage();

// Non-image file types that are also allowed (images are handled by startsWith check)
const EXTRA_ALLOWED_MIMETYPES = [
  'text/csv', 'application/vnd.ms-excel', // CSV files
];

const fileFilter = (req, file, cb) => {
  if (file.mimetype.startsWith('image/') || EXTRA_ALLOWED_MIMETYPES.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new ApiError(400, 'File type not allowed'), false);
  }
};

// Single-file upload middleware — use upload.single('image') in routes
// Multi-file upload — use upload.array('images', 5) for up to 5 files
const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB max
});

/**
 * Uploads a single file buffer to Cloudinary.
 *
 * @param {Buffer} fileBuffer - The file buffer from multer
 * @param {string} folder - Cloudinary folder name (e.g. 'resources', 'issues', 'profiles')
 * @returns {Promise<string>} The secure URL of the uploaded image
 */
const uploadToCloudinary = (fileBuffer, folder = 'fst-bookit') => {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        folder,
        resource_type: 'image',
      },
      (error, result) => {
        if (error) reject(new ApiError(500, 'Image upload failed'));
        else resolve(result.secure_url);
      }
    );

    stream.end(fileBuffer);
  });
};

/**
 * Uploads multiple file buffers to Cloudinary.
 *
 * @param {Array} files - Array of multer file objects
 * @param {string} folder - Cloudinary folder name
 * @returns {Promise<string[]>} Array of secure URLs
 */
const uploadMultipleToCloudinary = async (files, folder = 'fst-bookit') => {
  const urls = await Promise.all(
    files.map((file) => uploadToCloudinary(file.buffer, folder))
  );
  return urls;
};

export { upload, uploadToCloudinary, uploadMultipleToCloudinary };
