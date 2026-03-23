/**
 * Custom error class for API errors.
 * Throw this anywhere in your code and the error handler middleware will catch it.
 *
 * Usage:
 *   throw new ApiError(404, 'Resource not found');
 *   throw new ApiError(400, 'Invalid input', { field: 'email', issue: 'already exists' });
 */
class ApiError extends Error {
  constructor(statusCode, message, details = null) {
    super(message);
    this.statusCode = statusCode;
    this.details = details;
  }
}

export default ApiError;
