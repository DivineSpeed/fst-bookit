/**
 * Wraps an async route handler to automatically catch errors
 * and forward them to the error handling middleware.
 *
 * Without this, every controller would need its own try-catch block.
 *
 * Usage:
 *   router.get('/resources', asyncHandler(async (req, res) => {
 *     const resources = await Resource.find();
 *     res.json({ success: true, data: resources });
 *   }));
 */
const asyncHandler = (fn) => (req, res, next) => {
  Promise.resolve(fn(req, res, next)).catch(next);
};

export default asyncHandler;
