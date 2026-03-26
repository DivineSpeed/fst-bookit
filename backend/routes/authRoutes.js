import express from 'express';
import admin from '../config/firebase.js';
import User from '../models/user.js';
import { authMiddleware } from '../middlewares/auth.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';

const router = express.Router();

/**
 * POST /api/auth/sync
 * Called after Firebase login on the Flutter side.
 * Creates the MongoDB user if it doesn't exist yet, or returns the existing one.
 *
 * Headers: Authorization: Bearer <Firebase ID Token>
 * Body:    { name, role, profileImage?, playerId? } — role, profileImage, and playerId are only used on first sync (account creation); playerId is also saved for returning users if provided
 */
router.post('/sync', asyncHandler(async (req, res) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new ApiError(401, 'No token provided');
  }

  const token = authHeader.split('Bearer ')[1];
  const decodedToken = await admin.auth().verifyIdToken(token);

  // Check if user already exists in MongoDB
  let user = await User.findOne({ firebaseUid: decodedToken.uid });

  if (user) {
    // Update playerId on every login (device may change between sessions)
    const { playerId } = req.body;
    if (playerId) {
      user.onesignalPlayerId = playerId;
      await user.save();
    }
    return res.json({ success: true, message: 'User already synced', data: user });
  }

  // Create new user in MongoDB
  const { name, role, profileImage, playerId } = req.body;

  if (!name || !role) {
    throw new ApiError(400, 'Name and role are required for new users');
  }

  // Only allow self-registration as teacher or club — admins must be created manually
  const ALLOWED_SELF_REGISTER_ROLES = ['teacher', 'club'];
  if (!ALLOWED_SELF_REGISTER_ROLES.includes(role)) {
    throw new ApiError(403, 'Cannot self-register with this role');
  }

  user = await User.create({
    firebaseUid: decodedToken.uid,
    name,
    email: decodedToken.email,
    role,
    ...(profileImage && { profileImage }),
    ...(playerId && { onesignalPlayerId: playerId }),
  });

  res.status(201).json({ success: true, message: 'User created', data: user });
}));

/**
 * GET /api/auth/me
 * Returns the current authenticated user's profile.
 */
router.get('/me', authMiddleware, asyncHandler(async (req, res) => {
  res.json({ success: true, data: req.user });
}));

/**
 * PATCH /api/auth/onesignal
 * Flutter calls this after login to register the device's OneSignal player ID.
 * Required for push notifications to work.
 */
router.patch('/onesignal', authMiddleware, asyncHandler(async (req, res) => {
  const { playerId } = req.body;
  if (!playerId) throw new ApiError(400, 'playerId is required');

  req.user.onesignalPlayerId = playerId;
  await req.user.save();

  res.json({ success: true, message: 'Player ID saved' });
}));

export default router;
