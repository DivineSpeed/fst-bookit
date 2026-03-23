import express from 'express';
import { authMiddleware } from '../middlewares/auth.js';
import {
  getMyNotifications,
  markAsRead,
  markAllAsRead,
} from '../controllers/notificationController.js';

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

// Get current user's notifications
router.get('/', getMyNotifications);

// Mark all as read (must come before /:id to avoid route conflict)
router.patch('/read-all', markAllAsRead);

// Mark a single notification as read
router.patch('/:id/read', markAsRead);

export default router;
