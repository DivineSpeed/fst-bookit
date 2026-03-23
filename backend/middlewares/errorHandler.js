import ApiError from '../utils/ApiError.js';

/**
 * Centralized error handling middleware.
 * Must be registered LAST in server.js (after all routes).
 *
 * Catches:
 * - ApiError instances (thrown intentionally with a status code)
 * - Mongoose validation errors (status 400)
 * - Mongoose cast errors, e.g. invalid ObjectId (status 400)
 * - Unexpected errors (status 500)
 */
const errorHandler = (err, req, res, next) => {
  // ApiError — intentionally thrown
  if (err instanceof ApiError) {
    return res.status(err.statusCode).json({
      success: false,
      message: err.message,
      ...(err.details && { details: err.details }),
    });
  }

  // Mongoose validation error
  if (err.name === 'ValidationError') {
    const details = Object.values(err.errors).map((e) => ({
      field: e.path,
      message: e.message,
    }));
    return res.status(400).json({
      success: false,
      message: 'Validation failed',
      details,
    });
  }

  // Mongoose CastError (e.g. invalid ObjectId)
  if (err.name === 'CastError') {
    return res.status(400).json({
      success: false,
      message: `Invalid ${err.path}: ${err.value}`,
    });
  }

  // Mongoose duplicate key error
  if (err.code === 11000) {
    const field = Object.keys(err.keyValue)[0];
    return res.status(409).json({
      success: false,
      message: `Duplicate value for '${field}'`,
    });
  }

  // Unexpected error
  console.error('Unhandled error:', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error',
  });
};

export default errorHandler;
